import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:book/config/service/cache_keys.dart';
import 'package:book/config/service/cache_repository.dart';
import 'package:book/models/books.dart';
import 'package:book/models/user_library.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

/// Where a book stands in the user's library.
enum LibraryStatus {
  /// Not in the library at all.
  notInLibrary,

  /// In the library and the EPUB file is on this device.
  onDevice,

  /// In the library (cache or cloud) but the EPUB must be downloaded again.
  notOnDevice,
}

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

  // Firestore collection that holds every user's library records.
  // Document ID: {uid}_{gutenbergId}.
  CollectionReference<Map<String, dynamic>> get _collection =>
      FirebaseFirestore.instance.collection('user_library');

  // ---------------------------------------------------------------------
  // Trending / popular / search (unchanged)
  // ---------------------------------------------------------------------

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

  // ---------------------------------------------------------------------
  // Download check
  // ---------------------------------------------------------------------

  /// Looks the book up on Project Gutenberg (via Gutendex).
  /// Returns the EPUB download URL, or null if no matching EPUB exists.
  Future<String?> checkDownload({
    required String title,
    required List<String> authors,
  }) async {
    final dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 15)));

    final response = await dio.get(
      gutendexUrl,
      queryParameters: {'search': title},
      options: Options(receiveTimeout: const Duration(seconds: 30)),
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

      if (!titleMatches ||
          !authorMatches ||
          epubUrl is! String ||
          epubUrl.isEmpty) {
        continue;
      }

      return epubUrl;
    }

    return null;
  }

  // ---------------------------------------------------------------------
  // Library
  // ---------------------------------------------------------------------

  /// Tells the UI, before downloading, whether the book is already in the
  /// library. Checks the local cache first, then Firestore (signed-in only).
  Future<LibraryStatus> getLibraryStatus(Book book) async {
    final workId = book.openLibraryWorkId;
    if (workId == null) return LibraryStatus.notInLibrary;

    final user = FirebaseAuth.instance.currentUser;

    final entry = await _findInCache(workId, user?.uid);
    if (entry != null) {
      return await getLocalFile(entry.id) != null
          ? LibraryStatus.onDevice
          : LibraryStatus.notOnDevice;
    }

    if (user != null && await _findInFirestore(user.uid, workId)) {
      return LibraryStatus.notOnDevice;
    }

    return LibraryStatus.notInLibrary;
  }

  /// Every book in the library (from the cache, so it works offline).
  /// Use [getLocalFile] on each one to see whether it must be downloaded.
  Future<List<UserLibrary>> getLibrary() async {
    final library = await _loadLibrary(FirebaseAuth.instance.currentUser?.uid);
    return library.books;
  }

  /// The EPUB file for a library book, or null if it is not on this device.
  Future<File?> getLocalFile(String id) async {
    final directory = await _booksDirectory();
    final file = File('${directory.path}/$id.epub');
    return await file.exists() ? file : null;
  }

  /// Downloads the EPUB and saves the record to the cache, and to Firestore
  /// when a user is signed in. The same method re-downloads a library book
  /// on a new device: pass [UserLibrary.book] and [UserLibrary.downloadUrl].
  Future<UserLibrary> downloadBook({
    required Book book,
    required String downloadUrl,
    void Function(int received, int total)? onProgress,
  }) async {
    // The library ID is the Project Gutenberg ID found in the URL.
    final idMatch = RegExp(
      r'(?:/ebooks/|/cache/epub/)(\d+)',
    ).firstMatch(downloadUrl);

    if (idMatch == null) {
      throw Exception('Could not read the book ID from the download URL.');
    }

    final id = idMatch.group(1)!;
    final user = FirebaseAuth.instance.currentUser;

    final before = await _loadLibrary(user?.uid);
    final existing = before.findBook(id);

    // Already on this device: nothing to download.
    if (existing != null && await getLocalFile(id) != null) {
      return existing;
    }

    // Keep reading progress that is already in the cloud (new device).
    UserLibrary? remote;

    if (user != null) {
      try {
        final snapshot = await _collection.doc('${user.uid}_$id').get();
        final remoteData = snapshot.data();

        if (snapshot.exists && remoteData != null) {
          remote = UserLibrary.fromMap(remoteData);
        }
      } on FirebaseException {
        // Offline or unavailable: continue with local data only.
      }
    }

    final directory = await _booksDirectory();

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

      // Replace an old file only after a successful download.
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

    // Open Library returns hundreds of ISBNs and subjects for some books.
    // Trim them so the cache and Firestore records stay small.
    final fresh =
        existing ??
        UserLibrary(
          id: id,
          book: book.copyWith(
            gutenbergId: int.tryParse(id),
            isbn: book.isbn?.take(5).toList(),
            subjects: book.subjects?.take(20).toList(),
          ),
          downloadUrl: downloadUrl,
          dateAdded: DateTime.now(),
        );

    final record = _pickNewer(
      fresh,
      remote,
    ).copyWith(downloadUrl: downloadUrl);

    // Read again before saving: another download may have finished while
    // this one was running, and we must not overwrite its record.
    final latest = await _loadLibrary(user?.uid);

    await _cacheRepository.save(
      CacheKeys.library,
      latest.addOrUpdateBook(record).toJson(),
    );

    if (user != null) {
      // Not awaited: offline, Firestore queues the write and sends it
      // automatically when the connection returns.
      unawaited(
        _collection
            .doc('${user.uid}_$id')
            .set({...record.toMap(), 'userId': user.uid})
            .catchError((_) {}),
      );
    }

    return record;
  }

  /// Saves reading progress. Always written to the cache; written to
  /// Firestore only when [syncToCloud] is true (call it when the reader
  /// closes or the app goes to the background).
  Future<UserLibrary> updateProgress({
    required String id,
    required double progress,
    int? currentPage,
    int? totalPages,
    Map<String, dynamic>? locator,
    bool syncToCloud = false,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    final library = await _loadLibrary(user?.uid);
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
        _collection
            .doc('${user.uid}_$id')
            .set({...updated.toMap(), 'userId': user.uid})
            .catchError((_) {}),
      );
    }

    return updated;
  }

  /// Call right after sign-in or sign-up. Safe to call again at any time.
  ///
  /// 1. Drops a cache that belongs to a different account.
  /// 2. Merges guest/local records with the cloud (newer lastReadAt wins,
  ///    the cloud wins ties).
  /// 3. Saves the result to the cache, tagged with the user's uid.
  /// 4. Pushes records the cloud does not have the latest version of.
  Future<void> syncLibrary() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final local = await _loadLibrary(user.uid);

    final merged = <String, UserLibrary>{
      for (final entry in local.books) entry.id: entry,
    };

    // IDs the cloud still needs: local-only records and records where the
    // local copy is newer.
    final toPush = <String>{...merged.keys};

    final snapshot = await _collection
        .where('userId', isEqualTo: user.uid)
        .get();

    for (final doc in snapshot.docs) {
      final remote = UserLibrary.fromMap(doc.data());
      final mine = merged[remote.id];

      if (mine == null) {
        merged[remote.id] = remote;
        continue;
      }

      final winner = _pickNewer(mine, remote);
      merged[remote.id] = winner;

      if (identical(winner, remote)) {
        toPush.remove(remote.id);
      }
    }

    await _cacheRepository.save(
      CacheKeys.library,
      Library(userId: user.uid, books: merged.values.toList()).toJson(),
    );

    if (toPush.isEmpty) return;

    final batch = FirebaseFirestore.instance.batch();

    for (final id in toPush) {
      batch.set(_collection.doc('${user.uid}_$id'), {
        ...merged[id]!.toMap(),
        'userId': user.uid,
      });
    }

    unawaited(batch.commit().catchError((_) {}));
  }

  /// Call on sign-out. Gives pending cloud writes a few seconds to go out,
  /// then deletes every downloaded EPUB and the cached library.
  Future<void> clearLibrary() async {
    try {
      await FirebaseFirestore.instance.waitForPendingWrites().timeout(
        const Duration(seconds: 5),
      );
    } catch (_) {
      // Offline or slow: continue. Unsent progress is lost.
    }

    await _wipeLocal();
  }

  // ---------------------------------------------------------------------
  // Private helpers
  // ---------------------------------------------------------------------

  Future<Library?> _readCache() async {
    final cached = await _cacheRepository.get(CacheKeys.library);

    if (cached == null) return null;

    try {
      return Library.fromJson(cached);
    } catch (_) {
      return null;
    }
  }

  /// Reads the cached library and enforces ownership.
  /// Guest data (userId == null) and the current user's data are kept.
  /// Data that belongs to a different account is deleted, files included.
  Future<Library> _loadLibrary(String? uid) async {
    final cached = await _readCache();

    if (cached == null) return Library(userId: uid);

    if (cached.userId == null || cached.userId == uid) return cached;

    await _wipeLocal();
    return Library(userId: uid);
  }

  Future<void> _wipeLocal() async {
    final directory = await _booksDirectory();

    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }

    await _cacheRepository.remove(CacheKeys.library);
  }

  Future<Directory> _booksDirectory() async {
    final root = await getApplicationDocumentsDirectory();
    return Directory('${root.path}/inkling_books');
  }

  /// Newer lastReadAt wins. If neither is newer (or both are null), the
  /// remote copy wins.
  UserLibrary _pickNewer(UserLibrary local, UserLibrary? remote) {
    if (remote == null) return local;

    final localTime = local.lastReadAt;
    final remoteTime = remote.lastReadAt;

    if (localTime != null &&
        (remoteTime == null || localTime.isAfter(remoteTime))) {
      return local;
    }

    return remote;
  }

  Future<UserLibrary?> _findInCache(String workId, String? uid) async {
    final cached = await _readCache();

    // Ignore a cache that belongs to another account.
    if (cached == null || (cached.userId != null && cached.userId != uid)) {
      return null;
    }

    for (final entry in cached.books) {
      if (entry.book.openLibraryWorkId == workId) return entry;
    }

    return null;
  }

  Future<bool> _findInFirestore(String uid, String workId) async {
    try {
      final snapshot = await _collection
          .where('userId', isEqualTo: uid)
          .where('book.openLibraryWorkId', isEqualTo: workId)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } on FirebaseException {
      // Offline with nothing stored locally: treat as not in the library.
      return false;
    }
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
}

final booksRepositoryProvider = Provider<BooksRepository>((ref) {
  final cacheRepository = ref.read(cacheRepositoryProvider);

  return BooksRepository(cacheRepository);
});