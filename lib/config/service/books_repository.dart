import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:archive/archive_io.dart';
import 'package:flutter/material.dart';
import 'package:inkling/config/app_secret.dart';
import 'package:inkling/config/helper.dart';
import 'package:inkling/config/service/cache_keys.dart';
import 'package:inkling/config/service/cache_repository.dart';
import 'package:inkling/config/service/gutenberg_catalog.dart';
import 'package:inkling/models/books.dart';
import 'package:inkling/models/user_library.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Source;
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:xml/xml.dart';

enum LibraryStatus { notInLibrary, onDevice, notOnDevice }

class BooksRepository {
  final CacheRepository _cacheRepository;

  BooksRepository(this._cacheRepository);

  final String gutendexUrl = 'https://gutendex.com/books';

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://openlibrary.org',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {'User-Agent': 'Inkling/1.0 (contact: ${AppSecret.email})'},
    ),
  );

  static const Duration _cacheDuration = Duration(hours: 6);

  Future<void> _writeQueue = Future.value();

  Future<T> _serialized<T>(Future<T> Function() action) {
    final result = _writeQueue.then((_) => action());
    _writeQueue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<List<Book>> getTrendingBooks() async {
    List<Book>? cachedBooks;

    try {
      final cachedData = await _cacheRepository.get(CacheKeys.trendingBook);

      if (cachedData != null) {
        try {
          final Map<String, dynamic> cache =
              jsonDecode(cachedData) as Map<String, dynamic>;

          final fetchedAt = DateTime.tryParse(
            cache['fetchedAt'] as String? ?? '',
          );

          final booksData = cache['books'] as List<dynamic>?;

          if (booksData != null) {
            cachedBooks = booksData
                .map(
                  (item) =>
                      Book.fromMap(Map<String, dynamic>.from(item as Map)),
                )
                .toList();
          }

          if (cachedBooks != null &&
              fetchedAt != null &&
              DateTime.now().difference(fetchedAt) < _cacheDuration &&
              !fetchedAt.isAfter(DateTime.now())) {
            return cachedBooks;
          }
        } catch (_) {}
      }

      final response = await _dio.get(
        '/search.json',
        queryParameters: {
          'q': 'popular books',
          'sort': 'trending',
          'limit': 20,
          'fields':
              'key,title,author_name,first_publish_year,'
              'cover_i,edition_count,subject,isbn,description',
        },
      );

      final data = response.data as Map<String, dynamic>;
      final docs = data['docs'] as List<dynamic>? ?? [];

      final books = docs.map((item) {
        final json = Map<String, dynamic>.from(item as Map);

        final key = json['key'] as String?;
        final coverId = json['cover_i'] as int?;

        return Book.fromMap({
          'title': json['title'],
          'authors': json['author_name'],
          'description': json['description'] is String
              ? json['description']
              : (json['description'] is Map<String, dynamic>
                    ? json['description']['value']
                    : null),
          'coverUrl': coverId == null
              ? null
              : 'https://covers.openlibrary.org/b/id/$coverId-L.jpg',
          'languages': null,
          'subjects': json['subject'],
          'firstPublishYear': json['first_publish_year'],
          'publishDate': null,
          'publishers': null,
          'isbn': json['isbn'],
          'pageCount': null,
          'editionCount': json['edition_count'],
          'openLibraryWorkId': key?.startsWith('/works/') == true
              ? key!.split('/').last
              : null,
          'openLibraryEditionId': key?.startsWith('/books/') == true
              ? key!.split('/').last
              : null,
          'openLibraryCoverId': coverId,
          'source': 'open_library',
        });
      }).toList();

      final cacheData = jsonEncode({
        'fetchedAt': DateTime.now().toIso8601String(),
        'books': books.map((book) => book.toMap()).toList(),
      });

      await _cacheRepository.save(CacheKeys.trendingBook, cacheData);

      return books;
    } on DioException catch (error, stackTrace) {
      if (cachedBooks != null && cachedBooks.isNotEmpty) {
        return cachedBooks;
      }

      rethrow;
    }
  }

  Future<List<Book>> getPopularBooks() async {
    List<Book>? cachedBooks;

    try {
      final cachedData = await _cacheRepository.get(CacheKeys.popularBook);

      if (cachedData != null) {
        try {
          final cache = jsonDecode(cachedData) as Map<String, dynamic>;

          final fetchedAt = DateTime.tryParse(
            cache['fetchedAt'] as String? ?? '',
          );

          final booksData = cache['books'] as List<dynamic>?;

          if (booksData != null) {
            cachedBooks = booksData
                .map(
                  (item) =>
                      Book.fromMap(Map<String, dynamic>.from(item as Map)),
                )
                .toList();
          }

          final now = DateTime.now();

          if (cachedBooks != null &&
              fetchedAt != null &&
              !fetchedAt.isAfter(now) &&
              now.difference(fetchedAt) < _cacheDuration) {
            return cachedBooks;
          }
        } catch (_) {}
      }

      final response = await _dio.get(
        '/search.json',
        queryParameters: {
          'q': 'popular books',
          'sort': 'rating',
          'limit': 20,
          'fields':
              'key,title,author_name,first_publish_year,'
              'cover_i,edition_count,subject,isbn,description,'
              'ratings_average',
        },
      );

      final data = response.data as Map<String, dynamic>;
      final docs = data['docs'] as List<dynamic>? ?? [];

      final books = docs.map((item) {
        final json = Map<String, dynamic>.from(item as Map);

        final key = json['key'] as String?;
        final coverId = json['cover_i'] as int?;

        return Book.fromMap({
          'title': json['title'],
          'authors': json['author_name'],
          'description': json['description'] is String
              ? json['description']
              : (json['description'] is Map<String, dynamic>
                    ? json['description']['value']
                    : null),
          'coverUrl': coverId == null
              ? null
              : 'https://covers.openlibrary.org/b/id/$coverId-L.jpg',
          'languages': null,
          'subjects': json['subject'],
          'firstPublishYear': json['first_publish_year'],
          'publishDate': null,
          'publishers': null,
          'isbn': json['isbn'],
          'pageCount': null,
          'editionCount': json['edition_count'],
          'openLibraryWorkId': key?.startsWith('/works/') == true
              ? key!.split('/').last
              : null,
          'openLibraryEditionId': key?.startsWith('/books/') == true
              ? key!.split('/').last
              : null,
          'openLibraryCoverId': coverId,
          'ratingsAverage': (json['ratings_average'] as num?)?.toDouble(),
          'source': 'open_library',
        });
      }).toList();

      await _cacheRepository.save(
        CacheKeys.popularBook,
        jsonEncode({
          'fetchedAt': DateTime.now().toIso8601String(),
          'books': books.map((book) => book.toMap()).toList(),
        }),
      );

      return books;
    } on DioException catch (error, stackTrace) {
      if (cachedBooks != null && cachedBooks.isNotEmpty) {
        return cachedBooks;
      }

      rethrow;
    }
  }

  Future<List<Book>> searchBook({required String title, int page = 1}) async {
    try {
      final response = await _dio.get(
        '/search.json',
        queryParameters: {
          'title': title,
          'limit': 20,
          'page': page,
          'fields':
              'key,title,author_name,first_publish_year,'
              'cover_i,edition_count,subject,isbn,description',
        },
      );

      final data = response.data as Map<String, dynamic>;
      final docs = data['docs'] as List<dynamic>? ?? [];

      final books = docs.map((item) {
        final json = Map<String, dynamic>.from(item as Map);

        final key = json['key'] as String?;
        final coverId = json['cover_i'] as int?;

        return Book.fromMap({
          'title': json['title'],
          'authors': json['author_name'],
          'description': json['description'] is String
              ? json['description']
              : (json['description'] is Map<String, dynamic>
                    ? json['description']['value']
                    : null),
          'coverUrl': coverId == null
              ? null
              : 'https://covers.openlibrary.org/b/id/$coverId-L.jpg',
          'languages': null,
          'subjects': json['subject'],
          'firstPublishYear': json['first_publish_year'],
          'publishDate': null,
          'publishers': null,
          'isbn': json['isbn'],
          'pageCount': null,
          'editionCount': json['edition_count'],
          'openLibraryWorkId': key?.startsWith('/works/') == true
              ? key!.split('/').last
              : null,
          'openLibraryEditionId': key?.startsWith('/books/') == true
              ? key!.split('/').last
              : null,
          'openLibraryCoverId': coverId,
          'source': 'open_library',
        });
      }).toList();

      return books;
    } on DioException catch (error, stackTrace) {
      rethrow;
    }
  }

  Future<String?> checkDownload({
    required String title,
    required List<String> authors,
    String? openLibraryWorkId,
  }) async {
    final gutenbergUrl = await _findGutenbergEpub(title, authors);
    if (gutenbergUrl != null) return gutenbergUrl;

    if (openLibraryWorkId != null) {
      final archiveUrl = await _findArchiveEpub(openLibraryWorkId);
      if (archiveUrl != null) return archiveUrl;
    }

    return 'None';
  }

  Future<String?> _findGutenbergEpub(String title, List<String> authors) async {
    try {
      final fromCatalog = await GutenbergCatalog().find(
        title: title,
        authors: authors,
      );
      if (fromCatalog != null) return fromCatalog;
    } catch (e) {
      debugPrint('GUTENBERG LOOKUP ERROR: $e');
    }
    try {
      final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 8)));

      final requestedSurnames = authors
          .map(Helper.surname)
          .where((surname) => surname.isNotEmpty)
          .toList();

      final response = await dio.get(
        gutendexUrl,
        queryParameters: {'search': Helper.mainTitle(title).trim()},
        options: Options(receiveTimeout: const Duration(seconds: 8)),
      );

      final results =
          Map<String, dynamic>.from(response.data as Map)['results']
              as List<dynamic>? ??
          [];

      for (final item in results) {
        final candidate = Map<String, dynamic>.from(item as Map);

        if (!Helper.titlesMatch(title, candidate['title'] as String? ?? '')) {
          continue;
        }

        final candidateSurnames = (candidate['authors'] as List<dynamic>? ?? [])
            .map((author) {
              final map = Map<String, dynamic>.from(author as Map);
              return Helper.surname(map['name'] as String? ?? '');
            })
            .where((surname) => surname.isNotEmpty)
            .toList();

        final authorMatches =
            requestedSurnames.isEmpty ||
            candidateSurnames.isEmpty ||
            requestedSurnames.any(
              (requested) => candidateSurnames.any(
                (candidateSurname) =>
                    Helper.sameSurname(requested, candidateSurname),
              ),
            );

        if (!authorMatches) continue;

        final formats = Map<String, dynamic>.from(
          candidate['formats'] as Map? ?? {},
        );

        final epubUrl = formats['application/epub+zip'];

        if (epubUrl is String && epubUrl.isNotEmpty) return epubUrl;
      }
    } catch (e) {
      debugPrint('GUTENBERG LOOKUP ERROR: $e');
    }
    return null;
  }

  Future<String?> _findArchiveEpub(String workId) async {
    try {
      final dio = Dio(
        BaseOptions(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );

      final query = Uri.encodeQueryComponent(
        'openlibrary_work:$workId AND format:EPUB',
      );

      final search = await dio.get(
        'https://archive.org/advancedsearch.php'
        '?q=$query'
        '&fl%5B%5D=identifier&fl%5B%5D=language'
        '&sort%5B%5D=downloads+desc&rows=20&output=json',
      );

      final response = _asMap(search.data)['response'];
      final docs = response is Map
          ? (response['docs'] as List<dynamic>? ?? [])
          : <dynamic>[];

      var checked = 0;

      for (final item in docs) {
        if (checked >= 6) break;

        final doc = Map<String, dynamic>.from(item as Map);
        final identifier = doc['identifier'] as String?;

        if (identifier == null || !_isEnglish(doc['language'])) continue;

        checked++;

        try {
          final meta = await dio.get(
            'https://archive.org/metadata/$identifier/metadata',
          );

          final data = _asMap(meta.data);
          final metadata = data['result'] ?? data['metadata'] ?? data;

          if (metadata is Map &&
              _isFreeToDownload(Map<String, dynamic>.from(metadata))) {
            return 'https://archive.org/download/$identifier/$identifier.epub';
          }
        } on DioException {
          continue;
        }
      }

      return null;
    } on DioException {
      return null;
    }
  }

  bool _isFreeToDownload(Map<String, dynamic> metadata) {
    String text(String key) => metadata[key]?.toString().toLowerCase() ?? '';

    if (text('access-restricted-item') == 'true') return false;

    final license = text('licenseurl');

    return text('possible-copyright-status') == 'not_in_copyright' ||
        license.contains('publicdomain') ||
        license.contains('creativecommons.org');
  }

  bool _isEnglish(dynamic language) {
    final raw = language is List
        ? (language.isEmpty ? null : language.first)
        : language;

    final value = raw?.toString().toLowerCase().trim() ?? '';

    return value == 'eng' || value == 'en' || value == 'english';
  }

  Map<String, dynamic> _asMap(dynamic raw) {
    final decoded = raw is String ? jsonDecode(raw) : raw;
    return Map<String, dynamic>.from(decoded as Map);
  }

  Future<LibraryStatus> getLibraryStatus(Book book) async {
    final workId = book.openLibraryWorkId;
    if (workId == null) return LibraryStatus.notInLibrary;

    final user = FirebaseAuth.instance.currentUser;

    final entry = await Helper.findInCache(workId, user?.uid);
    if (entry != null) {
      return await getLocalFile(entry.id) != null
          ? LibraryStatus.onDevice
          : LibraryStatus.notOnDevice;
    }

    if (user != null && await Helper.findInFirestore(user.uid, workId)) {
      return LibraryStatus.notOnDevice;
    }

    return LibraryStatus.notInLibrary;
  }

  Future<List<UserLibrary>> getLibrary() async {
    final library = await Helper.loadLibrary(
      FirebaseAuth.instance.currentUser?.uid,
    );
    return library.books;
  }

  Future<File?> getLocalFile(String id) async {
    final directory = await Helper.booksDirectory();
    final file = File('${directory.path}/$id.epub');
    return await file.exists() ? file : null;
  }

  Future<UserLibrary> downloadBook({
    required Book book,
    required String downloadUrl,
    void Function(int received, int total)? onProgress,
  }) async {
    final uri = Uri.tryParse(downloadUrl);
    final String id;

    if (uri != null &&
        uri.host.endsWith('archive.org') &&
        uri.pathSegments.length >= 2 &&
        uri.pathSegments.first == 'download') {
      id = 'ia_${uri.pathSegments[1]}';
    } else if (uri != null && uri.host.endsWith('cloudinary.com')) {
      id = uri.pathSegments.last.replaceAll(RegExp(r'\.epub$'), '');
    } else {
      final idMatch = RegExp(r'(?:/ebooks/|/cache/epub/)(\d+)')
          .firstMatch(downloadUrl);

      if (idMatch == null) {
        throw Exception('Could not read the book ID from the download URL.');
      }

      id = idMatch.group(1)!;
    }
    final user = FirebaseAuth.instance.currentUser;

    final before = await Helper.loadLibrary(user?.uid);
    final existing = before.findBook(id);

    if (existing != null && await getLocalFile(id) != null) {
      return existing;
    }

    UserLibrary? remote;

    if (user != null) {
      try {
        final snapshot = await Helper.collection.doc('${user.uid}_$id').get();
        final remoteData = snapshot.data();

        if (snapshot.exists && remoteData != null) {
          remote = UserLibrary.fromMap(remoteData);
        }
      } on FirebaseException {}
    }

    final directory = await Helper.booksDirectory();

    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    final destination = File('${directory.path}/$id.epub');
    final temporary = File('${destination.path}.part');

    try {
      if (await temporary.exists()) {
        await temporary.delete();
      }

      final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 15)));

      await dio.download(
        downloadUrl,
        temporary.path,
        onReceiveProgress: onProgress,
        options: Options(
          followRedirects: true,
          receiveTimeout: const Duration(minutes: 3),
          validateStatus: (status) =>
              status != null && status >= 200 && status < 300,
        ),
      );

      if (!await temporary.exists() || await temporary.length() == 0) {
        throw Exception('The downloaded EPUB file is empty.');
      }
      final header = await temporary.openRead(0, 4).first;

      if (header.length < 4 || header[0] != 0x50 || header[1] != 0x4B) {
        throw Exception('The downloaded file is not a valid EPUB.');
      }

      if (await destination.exists()) {
        await destination.delete();
      }

      await temporary.rename(destination.path);
    } catch (_) {
      if (await temporary.exists()) {
        await temporary.delete();
      }

      rethrow;
    }

    final fresh =
        existing ??
        UserLibrary(
          id: id,

          book: book.copyWith(
            gutenbergId: int.tryParse(id),
            internetArchiveId: id.startsWith('ia_') ? id.substring(3) : null,
            internetArchiveUrl: id.startsWith('ia_')
                ? 'https://archive.org/details/${id.substring(3)}'
                : null,
            isbn: book.isbn?.take(5).toList(),
            subjects: book.subjects?.take(20).toList(),
          ),
          downloadUrl: downloadUrl,
          dateAdded: DateTime.now(),
          source: Source.online,
        );

    final record = Helper.pickNewer(
      fresh,
      remote,
    ).copyWith(downloadUrl: downloadUrl);

    await _serialized(() async {
      final latest = await Helper.loadLibrary(user?.uid);

      await _cacheRepository.save(
        CacheKeys.library,
        latest.addOrUpdateBook(record).toJson(),
      );
    });

    if (user != null) {
      unawaited(
        Helper.collection
            .doc('${user.uid}_$id')
            .set({...record.toMap(), 'userId': user.uid})
            .catchError((_) {}),
      );
    }

    return record;
  }

  Future<UserLibrary> updateProgress({
    required String id,
    required double progress,
    int? currentPage,
    int? totalPages,
    Map<String, dynamic>? locator,
    bool syncToCloud = false,
  }) {
    return _serialized(() async {
      final user = FirebaseAuth.instance.currentUser;
      final library = await Helper.loadLibrary(user?.uid);
      final entry = library.findBook(id);

      if (entry == null) {
        throw Exception('This book is not in your library.');
      }

      final updated = entry.copyWith(
        progress: progress,
        currentPage: currentPage ?? entry.currentPage,
        totalPages: totalPages ?? entry.totalPages,
        locator: locator ?? entry.locator,
        lastReadAt: DateTime.now(),
      );

      await _cacheRepository.save(
        CacheKeys.library,
        library.addOrUpdateBook(updated).toJson(),
      );

      if (syncToCloud && user != null) {
        unawaited(
          Helper.collection
              .doc('${user.uid}_$id')
              .set({...updated.toMap(), 'userId': user.uid})
              .catchError((_) {}),
        );
      }

      return updated;
    });
  }

  Future<void> syncLibrary() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final snapshot = await Helper.collection
        .where('userId', isEqualTo: user.uid)
        .get();

    final remoteEntries = [
      for (final doc in snapshot.docs) UserLibrary.fromMap(doc.data()),
    ];

    final toWrite = await _serialized<Map<String, UserLibrary>?>(() async {
      final local = await Helper.loadLibrary(user.uid);

      final merged = <String, UserLibrary>{
        for (final entry in local.books) entry.id: entry,
      };

      final toPush = <String>{...merged.keys};

      for (final remote in remoteEntries) {
        final mine = merged[remote.id];

        if (mine == null) {
          merged[remote.id] = remote;
          continue;
        }

        final winner = Helper.pickNewer(mine, remote);
        merged[remote.id] = winner;

        if (identical(winner, remote)) {
          toPush.remove(remote.id);
        }
      }
      toPush.removeWhere((id) => merged[id]!.pendingUpload);
      await _cacheRepository.save(
        CacheKeys.library,
        Library(userId: user.uid, books: merged.values.toList()).toJson(),
      );

      if (toPush.isEmpty) return null;

      return {for (final id in toPush) id: merged[id]!};
    });

    if (toWrite == null) return;

    final batch = FirebaseFirestore.instance.batch();

    for (final entry in toWrite.entries) {
      batch.set(Helper.collection.doc('${user.uid}_${entry.key}'), {
        ...entry.value.toMap(),
        'userId': user.uid,
      });
    }

    unawaited(batch.commit().catchError((_) {}));
  }

  Future<void> clearLibrary() async {
    try {
      await FirebaseFirestore.instance.waitForPendingWrites().timeout(
        const Duration(seconds: 5),
      );
    } catch (_) {}

    await _serialized(Helper.wipeLocal);
  }

  Future<void> deleteBooks(Set<String> ids) async {
    final user = FirebaseAuth.instance.currentUser;
    final directory = await Helper.booksDirectory();

    await _serialized(() async {
      final library = await Helper.loadLibrary(user?.uid);

      await _cacheRepository.save(
        CacheKeys.library,
        library
            .copyWith(
              books: library.books
                  .where((book) => !ids.contains(book.id))
                  .toList(),
            )
            .toJson(),
      );
    });

    for (final id in ids) {
      final file = File('${directory.path}/$id.epub');
      if (await file.exists()) await file.delete();
    }

    if (user != null) {
      final batch = FirebaseFirestore.instance.batch();

      for (final id in ids) {
        batch.delete(Helper.collection.doc('${user.uid}_$id'));
      }

      unawaited(batch.commit().catchError((_) {}));
    }
  }

  Future<UserLibrary> importBook({required File file}) async {
    if (!file.path.toLowerCase().endsWith('.epub')) {
      throw Exception('Only EPUB files can be imported.');
    }

    final user = FirebaseAuth.instance.currentUser;
    final id = 'imp_${DateTime.now().millisecondsSinceEpoch}';

    final directory = await Helper.booksDirectory();
    if (!await directory.exists()) {
      await directory.create(recursive: true);
    }

    final destination = await file.copy('${directory.path}/$id.epub');

    String? epubTitle;
    String? epubDescription;
    String? epubPublisher;
    List<String> epubAuthors = [];
    List<String> epubLanguages = [];
    String? coverUrl; // local file path until uploaded

    try {
      final archive = ZipDecoder().decodeBytes(await destination.readAsBytes());

      final container = XmlDocument.parse(
        utf8.decode(
          archive.findFile('META-INF/container.xml')!.content as List<int>,
        ),
      );

      final opfPath = container
          .findAllElements('rootfile')
          .first
          .getAttribute('full-path')!;

      final opf = XmlDocument.parse(
        utf8.decode(archive.findFile(opfPath)!.content as List<int>),
      );

      final items = opf.findAllElements('item').toList();

      final coverMetaId = opf
          .findAllElements('meta')
          .where((meta) => meta.getAttribute('name') == 'cover')
          .map((meta) => meta.getAttribute('content'))
          .firstOrNull;

      final coverItem =
          items
              .where(
                (item) => (item.getAttribute('properties') ?? '')
                    .split(' ')
                    .contains('cover-image'),
              )
              .firstOrNull ??
          items
              .where((item) => item.getAttribute('id') == coverMetaId)
              .firstOrNull ??
          items
              .where(
                (item) =>
                    (item.getAttribute('media-type') ?? '').startsWith(
                      'image/',
                    ) &&
                    '${item.getAttribute('id')}${item.getAttribute('href')}'
                        .toLowerCase()
                        .contains('cover'),
              )
              .firstOrNull;

      final coverPath = Uri.parse(opfPath)
          .resolve(Uri.decodeFull(coverItem!.getAttribute('href')!))
          .path;

      final coverBytes = archive.findFile(coverPath)!.content as List<int>;

      // Save the cover locally; it gets uploaded later with the book.
      final ext = coverPath.contains('.') ? coverPath.split('.').last : 'jpg';
      final coverFile = File('${directory.path}/${id}_cover.$ext');
      await coverFile.writeAsBytes(coverBytes);
      coverUrl = coverFile.path;
    } catch (_) {}

    final record = UserLibrary(
      id: id,
      source: Source.import,
      book: Book.fromMap({
        'title':
            epubTitle ??
            file.path
                .split(Platform.pathSeparator)
                .last
                .replaceAll(RegExp(r'\.epub$', caseSensitive: false), ''),
        'authors': epubAuthors,
        'description': epubDescription,
        'languages': epubLanguages,
        'publishers': epubPublisher == null ? null : [epubPublisher],
        'coverUrl': coverUrl,
        'source': 'import',
      }),
      downloadUrl: '',
      pendingUpload: true,
      dateAdded: DateTime.now(),
    );

    await _serialized(() async {
      final latest = await Helper.loadLibrary(user?.uid);
      await _cacheRepository.save(
        CacheKeys.library,
        latest.addOrUpdateBook(record).toJson(),
      );
    });

    // Try right away; if offline this just fails quietly and retries later.
    unawaited(uploadPendingImports().catchError((_) {}));

    return record;
  }

  bool _uploadingImports = false;

  Future<String> _uploadToCloudinary({
    required String resource, // 'raw' or 'image'
    required String publicId,
    required MultipartFile file,
  }) async {
    final response =
        await Dio(
          BaseOptions(
            connectTimeout: const Duration(seconds: 15),
            sendTimeout: const Duration(minutes: 3),
            receiveTimeout: const Duration(minutes: 1),
          ),
        ).post(
          'https://api.cloudinary.com/v1_1/${AppSecret.cloudinaryCloudName}/$resource/upload',
          data: FormData.fromMap({
            'upload_preset': AppSecret.cloudinaryUploadPreset,
            'public_id': publicId,
            'file': file,
          }),
        );
    return (response.data as Map)['secure_url'] as String;
  }

  Future<void> uploadPendingImports() async {
    if (_uploadingImports) return;
    _uploadingImports = true;

    try {
      final user = FirebaseAuth.instance.currentUser;
      final directory = await Helper.booksDirectory();
      final library = await Helper.loadLibrary(user?.uid);
      final pending = library.books.where((b) => b.pendingUpload).toList();

      for (final entry in pending) {
        try {
          final epub = File('${directory.path}/${entry.id}.epub');
          if (!await epub.exists()) continue;

          final downloadUrl = await _uploadToCloudinary(
            resource: 'raw',
            publicId: '${entry.id}.epub',
            file: await MultipartFile.fromFile(
              epub.path,
              filename: '${entry.id}.epub',
            ),
          );

          var coverUrl = entry.book.coverUrl;
          if (coverUrl != null && !coverUrl.startsWith('http')) {
            final coverFile = File(coverUrl);
            if (await coverFile.exists()) {
              try {
                coverUrl = await _uploadToCloudinary(
                  resource: 'image',
                  publicId: '${entry.id}_cover',
                  file: await MultipartFile.fromFile(
                    coverFile.path,
                    filename: coverFile.path.split('/').last,
                  ),
                );
                // await coverFile.delete();
              } catch (_) {
                continue; // retry the whole entry next time
              }
            } else {
              coverUrl = null;
            }
          }

          UserLibrary? saved;
          await _serialized(() async {
            final latest = await Helper.loadLibrary(user?.uid);
            final current = latest.findBook(entry.id);
            if (current == null) return; // deleted while uploading

            saved = current.copyWith(
              downloadUrl: downloadUrl,
              pendingUpload: false,
              book: current.book.copyWith(coverUrl: coverUrl),
            );

            await _cacheRepository.save(
              CacheKeys.library,
              latest.addOrUpdateBook(saved!).toJson(),
            );
          });

          if (saved != null && user != null) {
            unawaited(
              Helper.collection
                  .doc('${user.uid}_${entry.id}')
                  .set({...saved!.toMap(), 'userId': user.uid})
                  .catchError((_) {}),
            );
          }
        } catch (_) {
          // Offline or failed: stays pending, retried on next trigger.
        }
      }
    } finally {
      _uploadingImports = false;
    }
  }
}

final booksRepositoryProvider = Provider<BooksRepository>((ref) {
  final cacheRepository = ref.read(cacheRepositoryProvider);

  return BooksRepository(cacheRepository);
});
