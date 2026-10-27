import 'dart:convert';
import 'dart:io';

import 'package:book/config/service/cache_keys.dart';
import 'package:book/config/service/cache_repository.dart';
import 'package:book/models/books.dart';
import 'package:book/models/user_library.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

class BooksRepository {
  final CacheRepository _cacheRepository;

  BooksRepository(this._cacheRepository);

  final String gutendexUrl = 'https://gutendex.com/books';

  final Dio _dio = Dio(
    BaseOptions(
      baseUrl: 'https://openlibrary.org',
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 15),
      headers: {
        'User-Agent': 'Inkling/1.0 (contact: abdulbazeetbalogun4@gmail.com)',
      },
    ),
  );

  // Cache validity duration.
  static const Duration _cacheDuration = Duration(hours: 6);

  Future<List<Book>> getTrendingBooks() async {
    List<Book>? cachedBooks;

    try {
      // 1. Read the cache first.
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

          // 2. Return cached books if they are still valid.
          if (cachedBooks != null &&
              fetchedAt != null &&
              DateTime.now().difference(fetchedAt) < _cacheDuration &&
              !fetchedAt.isAfter(DateTime.now())) {
            return cachedBooks;
          }
        } catch (_) {
          // Invalid cache: continue to fetch fresh data.
        }
      }

      // 3. Cache is missing or expired. Fetch from Open Library.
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
      // 4. Convert Open Library JSON into your unified Book model.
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

      // 5. Cache the books and the time they were fetched.
      final cacheData = jsonEncode({
        'fetchedAt': DateTime.now().toIso8601String(),
        'books': books.map((book) => book.toMap()).toList(),
      });

      await _cacheRepository.save(CacheKeys.trendingBook, cacheData);

      return books;
    } on DioException catch (error, stackTrace) {
      //   debugPrint('TRENDING REQUEST FAILED');
      //   debugPrint('URL: ${error.requestOptions.uri}');
      //   debugPrint('HTTP status: ${error.response?.statusCode}');
      //   debugPrint('Response body: ${error.response?.data}');
      //   debugPrint('Dio error type: ${error.type}');
      // debugPrint('Error message: ${error.message}');
      // debugPrintStack(stackTrace: stackTrace);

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
        } catch (_) {
          // Invalid cache: fetch fresh data.
        }
      }

      final response = await _dio.get(
        '/search.json',
        queryParameters: {
          'q': 'popular books',
          'sort': 'rating',
          'limit': 20,
          'fields':
              'key,title,author_name,first_publish_year,'
              'cover_i,edition_count,subject,isbn,description'
              'ratings_average',
        },
      );

      final data = response.data as Map<String, dynamic>;
      final docs = data['docs'] as List<dynamic>? ?? [];

      final books = docs.map((item) {
        final json = Map<String, dynamic>.from(item as Map);

        final key = json['key'] as String?;
        final coverId = json['cover_i'] as int?;

        // print('yes');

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
      // debugPrint('TRENDING REQUEST FAILED');
      // debugPrint('URL: ${error.requestOptions.uri}');
      // debugPrint('HTTP status: ${error.response?.statusCode}');
      // debugPrint('Response body: ${error.response?.data}');
      // debugPrint('Dio error type: ${error.type}');
      // debugPrint('Error message: ${error.message}');
      // debugPrintStack(stackTrace: stackTrace);

      if (cachedBooks != null && cachedBooks.isNotEmpty) {
        return cachedBooks;
      }

      rethrow;
    }
  }

  Future<List<Book>> searchBook({required String title}) async {
    try {
      // 1. Read the cache first.

      // 3. Cache is missing or expired. Fetch from Open Library.
      final response = await _dio.get(
        '/search.json',
        queryParameters: {
          'title': title,
          'limit': 20,
          'fields':
              'key,title,author_name,first_publish_year,'
              'cover_i,edition_count,subject,isbn,description',
        },
      );

      final data = response.data as Map<String, dynamic>;
      final docs = data['docs'] as List<dynamic>? ?? [];
      // 4. Convert Open Library JSON into your unified Book model.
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
      // debugPrint('TRENDING REQUEST FAILED');
      // debugPrint('URL: ${error.requestOptions.uri}');
      // debugPrint('HTTP status: ${error.response?.statusCode}');
      // debugPrint('Response body: ${error.response?.data}');
      // debugPrint('Dio error type: ${error.type}');
      // debugPrint('Error message: ${error.message}');
      // debugPrintStack(stackTrace: stackTrace);

      rethrow;
    }
  }

  Future<bool> hasEpubDownload({
    required String title,
    required List<String> authors,
  }) async {
    try {
      final response = await Dio().get(
        gutendexUrl,
        queryParameters: {'search': title},
        options: Options(
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 30),
        ),
      );

      final data = Map<String, dynamic>.from(response.data as Map);
      final results = data['results'] as List<dynamic>? ?? [];

      final requestedAuthors = authors
          .map(_normalizeBookText)
          .where((author) => author.isNotEmpty)
          .toList();

      for (final item in results) {
        final candidate = Map<String, dynamic>.from(item as Map);
        final candidateTitle = candidate['title'] as String? ?? '';

        final candidateAuthors = (candidate['authors'] as List<dynamic>? ?? [])
            .map((item) {
              final author = Map<String, dynamic>.from(item as Map);
              return author['name'] as String? ?? '';
            })
            .where((name) => name.isNotEmpty)
            .toList();

        final titleMatches = _titlesMatch(title, candidateTitle);

        final authorMatches =
            requestedAuthors.isEmpty ||
            requestedAuthors.every(
              (requested) => candidateAuthors.any(
                (candidateAuthor) => _authorsMatch(requested, candidateAuthor),
              ),
            );

        final formats = Map<String, dynamic>.from(
          candidate['formats'] as Map? ?? {},
        );

        final epubUrl = formats['application/epub+zip'];
        final gutenbergId = candidate['id'];

        if (!titleMatches ||
            !authorMatches ||
            epubUrl is! String ||
            epubUrl.isEmpty ||
            gutenbergId == null) {
          continue;
        }

        // Save the URL and Gutenberg ID before returning true.
        final cachedUrls = await _getCachedDownloadUrls();

        cachedUrls[_epubLookupKey(title, authors)] = {
          'downloadUrl': epubUrl,
          'gutenbergId': gutenbergId.toString(),
        };

        await _cacheRepository.save(
          CacheKeys.downloadUrl,
          jsonEncode(cachedUrls),
        );

        return true;
      }

      return false;
    } on DioException {
      rethrow;
    }
  }

  Future<UserLibrary> downloadBook({
    required Book book,
    void Function(int received, int total)? onProgress,
  }) async {
    final title = book.title;

    if (title == null || title.trim().isEmpty) {
      throw Exception('This book has no valid title.');
    }

    final authors = (book.authors ?? <String>[]).whereType<String>().toList();

    // This method also caches the EPUB URL and Gutenberg ID.
    final available = await hasEpubDownload(title: title, authors: authors);

    if (!available) {
      throw Exception('No matching EPUB was found for "$title".');
    }

    final downloadUrls = await _getCachedDownloadUrls();
    final lookupKey = _epubLookupKey(title, authors);
    final downloadInfo = downloadUrls[lookupKey];

    if (downloadInfo is! Map ||
        downloadInfo['downloadUrl'] is! String ||
        downloadInfo['gutenbergId'] == null) {
      throw Exception('Could not retrieve the cached EPUB URL.');
    }

    final downloadUrl = downloadInfo['downloadUrl'] as String;
    final bookId = downloadInfo['gutenbergId'].toString();

    final user = FirebaseAuth.instance.currentUser;
    final cacheKey = CacheKeys.libraryForUser(user?.uid);

    // Read local progress first.
    final cachedLibrary = await _readCachedLibrary(cacheKey);
    final cachedIndex = cachedLibrary.indexWhere((item) => item.id == bookId);

    final cachedBook = cachedIndex == -1 ? null : cachedLibrary[cachedIndex];

    Map<String, dynamic>? firestoreData;
    DocumentReference<Map<String, dynamic>>? libraryRef;

    if (user != null) {
      libraryRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('library')
          .doc(bookId);

      final snapshot = await libraryRef.get();
      firestoreData = snapshot.data();
    }

    DateTime? parseDate(dynamic value) {
      if (value is String) return DateTime.tryParse(value);
      if (value is DateTime) return value;
      return null;
    }

    final firestoreProgress =
        (firestoreData?['progress'] as num?)?.toDouble() ?? 0.0;

    // Do not reset progress when downloading the same book again.
    final progress = cachedBook?.progress ?? firestoreProgress;

    final currentPage =
        cachedBook?.currentPage ??
        (firestoreData?['currentPage'] as num?)?.toInt() ??
        0;

    final totalPages =
        cachedBook?.totalPages ??
        (firestoreData?['totalPages'] as num?)?.toInt();

    final dateAdded =
        cachedBook?.dateAdded ??
        parseDate(firestoreData?['dateAdded']) ??
        DateTime.now();

    final lastReadAt =
        cachedBook?.lastReadAt ?? parseDate(firestoreData?['lastReadAt']);

    final cachedLocator = cachedBook?.locator;
    final firestoreLocator = firestoreData?['locator'];

    final locator =
        cachedLocator ??
        (firestoreLocator is Map
            ? Map<String, dynamic>.from(firestoreLocator)
            : null);

    final appDirectory = await getApplicationDocumentsDirectory();
    final booksDirectory = Directory('${appDirectory.path}/inkling_books');

    if (!await booksDirectory.exists()) {
      await booksDirectory.create(recursive: true);
    }

    final destinationPath = '${booksDirectory.path}/$bookId.epub';
    final temporaryPath = '$destinationPath.part';

    final destinationFile = File(destinationPath);
    final temporaryFile = File(temporaryPath);

    try {
      if (await temporaryFile.exists()) {
        await temporaryFile.delete();
      }

      await Dio().download(
        downloadUrl,
        temporaryPath,
        onReceiveProgress: onProgress,
        options: Options(
          followRedirects: true,
          connectTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(minutes: 3),
          validateStatus: (status) =>
              status != null && status >= 200 && status < 300,
        ),
      );

      if (!await temporaryFile.exists() || await temporaryFile.length() == 0) {
        throw Exception('The downloaded EPUB file is empty.');
      }

      // Replace an old file only after a successful download.
      if (await destinationFile.exists()) {
        await destinationFile.delete();
      }

      await temporaryFile.rename(destinationPath);

      final userLibrary = UserLibrary(
        id: bookId,
        book: book,
        downloadUrl: downloadUrl,
        localFilePath: destinationPath,
        currentPage: currentPage,
        totalPages: totalPages,
        progress: progress.clamp(0.0, 1.0).toDouble(),
        locator: locator,
        dateAdded: dateAdded,
        lastReadAt: lastReadAt,
      );

      // Always save the downloaded book to local cache.
      await _upsertCachedBook(userLibrary, cacheKey);

      // Save metadata to Firestore only if authenticated.
      if (libraryRef != null) {
        await libraryRef.set(
          userLibrary.toFirestoreMap(),
          SetOptions(merge: true),
        );
      }

      return userLibrary;
    } catch (_) {
      if (await temporaryFile.exists()) {
        await temporaryFile.delete();
      }

      rethrow;
    }
  }

  Future<void> syncGuestLibraryToFirestore() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('Sign in before syncing your library.');
    }

    final guestKey = CacheKeys.libraryForUser(null);
    final userKey = CacheKeys.libraryForUser(user.uid);

    final guestLibrary = await _readCachedLibrary(guestKey);
    final userLibrary = await _readCachedLibrary(userKey);

    for (final guestBook in guestLibrary) {
      final guestFile = File(guestBook.localFilePath);

      // Only sync books whose downloaded EPUB still exists.
      if (guestBook.localFilePath.isEmpty || !await guestFile.exists()) {
        continue;
      }

      final index = userLibrary.indexWhere((item) => item.id == guestBook.id);

      final libraryRef = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('library')
          .doc(guestBook.id);

      final snapshot = await libraryRef.get();
      final firestoreData = snapshot.data();

      UserLibrary mergedBook = guestBook;

      if (index != -1) {
        final existing = userLibrary[index];

        // Prefer the record with more reading progress.
        if (existing.progress > guestBook.progress) {
          mergedBook = existing;
        }
      }

      final firestoreProgress =
          (firestoreData?['progress'] as num?)?.toDouble() ?? 0.0;

      if (firestoreProgress > mergedBook.progress && firestoreData != null) {
        // Preserve newer Firestore reading progress.
        mergedBook = mergedBook.copyWith(
          currentPage: (firestoreData['currentPage'] as num?)?.toInt() ?? 0,
          totalPages: (firestoreData['totalPages'] as num?)?.toInt(),
          progress: firestoreProgress,
          locator: firestoreData['locator'] is Map
              ? Map<String, dynamic>.from(firestoreData['locator'] as Map)
              : null,
          lastReadAt: firestoreData['lastReadAt'] is String
              ? DateTime.tryParse(firestoreData['lastReadAt'] as String)
              : null,
        );
      }

      await libraryRef.set(
        mergedBook.toFirestoreMap(),
        SetOptions(merge: true),
      );

      final userIndex = userLibrary.indexWhere(
        (item) => item.id == mergedBook.id,
      );

      if (userIndex == -1) {
        userLibrary.add(mergedBook);
      } else {
        userLibrary[userIndex] = mergedBook;
      }
    }

    await _saveCachedLibrary(userKey, userLibrary);
  }

  //helper classes

  bool _titlesMatch(String requested, String result) {
    final a = _normalizeBookText(requested);
    final b = _normalizeBookText(result);

    if (a.isEmpty || b.isEmpty) return false;
    if (a == b) return true;

    // Allow subtitle differences when the shorter title is a full
    // phrase at the beginning of the longer title.
    return a.startsWith('$b ') || b.startsWith('$a ');
  }

  bool _authorsMatch(String requested, String result) {
    final a = _normalizeBookText(requested);
    final b = _normalizeBookText(result);

    if (a == b) return true;

    // Handle names such as "Charlotte Brontë" and "Brontë, Charlotte".
    final reversedA = _normalizeBookText(_reverseAuthorName(requested));
    final reversedB = _normalizeBookText(_reverseAuthorName(result));

    if (reversedA == b || reversedB == a) return true;

    return false;
  }

  String _reverseAuthorName(String name) {
    final parts = name.split(',');

    if (parts.length != 2) return name;

    return '${parts[1].trim()} ${parts[0].trim()}';
  }

  String _normalizeBookText(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp('[áàâäãå]'), 'a')
        .replaceAll(RegExp('[éèêë]'), 'e')
        .replaceAll(RegExp('[íìîï]'), 'i')
        .replaceAll(RegExp('[óòôöõ]'), 'o')
        .replaceAll(RegExp('[úùûü]'), 'u')
        .replaceAll('ñ', 'n')
        .replaceAll('ç', 'c')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  // Future<void> _cacheLibraryBook(
  //   UserLibrary userLibrary,
  //   String cacheKey,
  // ) async {
  //   final library = await _readCachedLibrary(cacheKey);

  //   final index = library.indexWhere((item) => item.id == userLibrary.id);

  //   if (index == -1) {
  //     library.add(userLibrary);
  //   } else {
  //     library[index] = userLibrary;
  //   }

  //   await _saveCachedLibrary(cacheKey, library);
  // }

  String _epubLookupKey(String title, List<String> authors) {
    final normalizedAuthors =
        authors
            .map(_normalizeBookText)
            .where((author) => author.isNotEmpty)
            .toList()
          ..sort();

    return '${_normalizeBookText(title)}|${normalizedAuthors.join(',')}';
  }

  Future<Map<String, dynamic>> _getCachedDownloadUrls() async {
    final cached = await _cacheRepository.get(CacheKeys.downloadUrl);

    if (cached == null) return {};

    try {
      return Map<String, dynamic>.from(jsonDecode(cached) as Map);
    } catch (_) {
      return {};
    }
  }

  Future<List<UserLibrary>> _readCachedLibrary(String key) async {
    final cached = await _cacheRepository.get(key);

    if (cached == null) return [];

    try {
      final items = jsonDecode(cached) as List<dynamic>;

      return items
          .map(
            (item) =>
                UserLibrary.fromMap(Map<String, dynamic>.from(item as Map)),
          )
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> _saveCachedLibrary(String key, List<UserLibrary> library) async {
    await _cacheRepository.save(
      key,
      jsonEncode(library.map((item) => item.toMap()).toList()),
    );
  }

  Future<void> _upsertCachedBook(
    UserLibrary userLibrary,
    String cacheKey,
  ) async {
    final library = await _readCachedLibrary(cacheKey);

    final index = library.indexWhere((item) => item.id == userLibrary.id);

    if (index == -1) {
      library.add(userLibrary);
    } else {
      library[index] = userLibrary;
    }

    await _saveCachedLibrary(cacheKey, library);
  }
}

final booksRepositoryProvider = Provider<BooksRepository>((ref) {
  final cacheRepository = ref.read(cacheRepositoryProvider);

  return BooksRepository(cacheRepository);
});
