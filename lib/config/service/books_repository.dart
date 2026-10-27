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
        'https://gutendex.com/books/',
        queryParameters: {'search': title},
      );

      final data = Map<String, dynamic>.from(response.data as Map);
      final results = data['results'] as List<dynamic>? ?? [];

      // debugPrint('Searching for title: $title');
      // debugPrint('Gutendex total matches: ${data['count']}');
      // debugPrint('Results on this page: ${results.length}');

      for (final item in results) {
        final book = Map<String, dynamic>.from(item as Map);

        final resultTitle = book['title'] as String? ?? '';

        final resultAuthors = (book['authors'] as List<dynamic>? ?? [])
            .map((item) {
              final author = Map<String, dynamic>.from(item as Map);
              return author['name'] as String? ?? '';
            })
            .where((name) => name.isNotEmpty)
            .toList();

        final formats = Map<String, dynamic>.from(
          book['formats'] as Map? ?? {},
        );

        final titleMatches = _titlesMatch(title, resultTitle);

        // If authors were supplied, require every supplied author to match.
        // If no authors were supplied, rely on the title comparison.
        final normalizedRequestedAuthors = authors
            .map(_normalizeBookText)
            .where((author) => author.isNotEmpty)
            .toList();

        final authorMatches =
            normalizedRequestedAuthors.isEmpty ||
            normalizedRequestedAuthors.every(
              (requestedAuthor) => resultAuthors.any(
                (resultAuthor) => _authorsMatch(requestedAuthor, resultAuthor),
              ),
            );

        final epubUrl = formats['application/epub+zip'];
        final hasEpub = epubUrl is String && epubUrl.isNotEmpty;

        // debugPrint('--- Gutendex candidate ---');
        // debugPrint('Title: $resultTitle');
        // debugPrint('Authors: $resultAuthors');
        // debugPrint('Title matches: $titleMatches');
        // debugPrint('Authors match: $authorMatches');
        // debugPrint('Has EPUB: $hasEpub');

        if (titleMatches && authorMatches && hasEpub) {
          // debugPrint('EPUB FOUND: $epubUrl');
          return true;
        }
      }

      debugPrint('No matching book with EPUB found.');
      return false;
    } on DioException catch (error) {
      // debugPrint('Gutendex EPUB check failed: ${error.message}');
      // debugPrint('Status: ${error.response?.statusCode}');
      // debugPrint('Response: ${error.response?.data}');
      rethrow;
    }
  }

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

  Future<UserLibrary> downloadBook({
    required Book book,
    void Function(int received, int total)? onProgress,
  }) async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      throw Exception('You must sign in to download books.');
    }

    final title = book.title;

    if (title == null || title.trim().isEmpty) {
      throw Exception('This book has no valid title.');
    }

    // Search Gutendex for the actual EPUB download.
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

    Map<String, dynamic>? matchedBook;
    String? epubUrl;

    final requestedAuthors = (book.authors ?? <String>[])
        .whereType<String>()
        .where((author) => author.trim().isNotEmpty)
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
            (requestedAuthor) => candidateAuthors.any(
              (candidateAuthor) =>
                  _authorsMatch(requestedAuthor, candidateAuthor),
            ),
          );

      final formats = Map<String, dynamic>.from(
        candidate['formats'] as Map? ?? {},
      );

      final candidateEpubUrl = formats['application/epub+zip'] as String?;

      if (titleMatches &&
          authorMatches &&
          candidateEpubUrl != null &&
          candidateEpubUrl.isNotEmpty) {
        matchedBook = candidate;
        epubUrl = candidateEpubUrl;
        break;
      }
    }

    if (matchedBook == null || epubUrl == null) {
      throw Exception('No matching EPUB was found for "$title".');
    }

    final rawId = matchedBook['id'];

    if (rawId == null) {
      throw Exception('Gutendex returned a book without an ID.');
    }

    final bookId = rawId.toString();

    final libraryRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid)
        .collection('library')
        .doc(bookId);

    // Preserve the existing reading progress if this book is
    // already in the user's library.
    final existingSnapshot = await libraryRef.get();
    final existingData = existingSnapshot.data();

    DateTime? parseDate(dynamic value) {
      if (value is String) return DateTime.tryParse(value);
      if (value is DateTime) return value;
      return null;
    }

    final dateAdded = parseDate(existingData?['dateAdded']) ?? DateTime.now();

    final currentPage = (existingData?['currentPage'] as num?)?.toInt() ?? 0;

    final totalPages = (existingData?['totalPages'] as num?)?.toInt();

    final progress = (existingData?['progress'] as num?)?.toDouble() ?? 0.0;

    final lastReadAt = parseDate(existingData?['lastReadAt']);

    final existingLocator = existingData?['locator'];

    final locator = existingLocator is Map
        ? Map<String, dynamic>.from(existingLocator)
        : null;

    // Prepare the app-private directory.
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

      // Download into a temporary file first.
      await Dio().download(
        epubUrl,
        temporaryPath,
        onReceiveProgress: onProgress,
        options: Options(
          followRedirects: true,
          receiveTimeout: const Duration(minutes: 3),
          validateStatus: (status) =>
              status != null && status >= 200 && status < 300,
        ),
      );

      if (!await temporaryFile.exists() || await temporaryFile.length() == 0) {
        throw Exception('The downloaded EPUB file is empty.');
      }

      // Replace the previous EPUB only after the download succeeds.
      if (await destinationFile.exists()) {
        await destinationFile.delete();
      }

      await temporaryFile.rename(destinationPath);

      final userLibrary = UserLibrary(
        id: bookId,
        book: book,
        downloadUrl: epubUrl,
        localFilePath: destinationPath,
        currentPage: currentPage,
        totalPages: totalPages,
        progress: progress.clamp(0.0, 1.0).toDouble(),
        locator: locator,
        dateAdded: dateAdded,
        lastReadAt: lastReadAt,
      );

      // Save metadata only. The EPUB and local path are not uploaded.
      await libraryRef.set(userLibrary.toMap(), SetOptions(merge: true));

      return userLibrary;
    } catch (_) {
      if (await temporaryFile.exists()) {
        await temporaryFile.delete();
      }

      rethrow;
    }
  }
}

final booksRepositoryProvider = Provider<BooksRepository>((ref) {
  final cacheRepository = ref.read(cacheRepositoryProvider);

  return BooksRepository(cacheRepository);
});
