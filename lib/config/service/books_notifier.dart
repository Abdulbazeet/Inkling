import 'dart:async';
import 'dart:io';

import 'package:inkling/config/service/books_repository.dart';
import 'package:inkling/config/service/download_notifier.dart';
import 'package:inkling/config/service/library_notifier.dart';
import 'package:inkling/models/books.dart';
import 'package:inkling/models/user_library.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class BooksNotifier extends AsyncNotifier<List<Book>> {
  late BooksRepository _booksRepository;
  @override
  FutureOr<List<Book>> build() {
    _booksRepository = ref.read(booksRepositoryProvider);

    return [];
  }

  Future<List<Book>> fetchTrendingBooks() async {
    //  debugPrint('1. fetchTrendingBooks() called');

    state = const AsyncValue.loading();

    try {
      //  debugPrint('2. Calling getTrendingBooks()');

      final books = await _booksRepository.getTrendingBooks();

      //  debugPrint('3. Repository returned ${books.length} books');

      state = AsyncValue.data(books);
      return books;
    } catch (e, st) {
      debugPrint('TRENDING ERROR: $e');
      debugPrintStack(stackTrace: st);

      state = AsyncValue.error(e, st);
      return [];
    }
  }

  Future<List<Book>> fetchPopularBooks() async {
    state = const AsyncValue.loading();
    try {
      final books = await _booksRepository.getPopularBooks();
      state = AsyncValue.data(books);
      return books;
    } catch (e, st) {
      debugPrintStack(stackTrace: st);

      state = AsyncValue.error(e, st);
      return [];
    }
  }

 Future<List<Book>> searchBooks({required String title, int page = 1}) async {
    if (page == 1) state = const AsyncValue.loading();
    try {
      final books = await _booksRepository.searchBook(title: title, page: page);
      if (page == 1) state = AsyncValue.data(books);
      return books;
    } catch (e, st) {
      debugPrintStack(stackTrace: st);
      if (page > 1) rethrow;
      state = AsyncValue.error(e, st);
      return [];
    }
  }

  Future<String?> checkDownload({
    required String title,
    required List<String> authors,
    String? openLibraryWorkId,
  }) async {
    try {
      final books = await _booksRepository.checkDownload(
        title: title,
        authors: authors,
        openLibraryWorkId: openLibraryWorkId,
      );
      return books;
    } catch (e, st) {
      debugPrintStack(stackTrace: st);
      return 'None';
    }
  }

  Future<UserLibrary> downloadBook({
    required Book book,
    required String downloadUrl,
  }) async {
    final progress = ref.read(downloadProgressProvider.notifier);

    // Mark as downloading right away, with unknown progress.
    progress.setProgress(downloadUrl, 0, 0);

    try {
      return await _booksRepository.downloadBook(
        book: book,
        downloadUrl: downloadUrl,
        onProgress: (received, total) =>
            progress.setProgress(downloadUrl, received, total),
      );
    } catch (e, st) {
      debugPrintStack(stackTrace: st);
      rethrow;
    } finally {
      progress.clear(downloadUrl);
    }
  }

  Future<LibraryStatus> checkLibrary({required Book book}) async {
    try {
      final status = await _booksRepository.getLibraryStatus(book);
      return status;
    } catch (e, st) {
      debugPrintStack(stackTrace: st);
      return LibraryStatus.notInLibrary;
    }
  }

  Future<List<UserLibrary>> getLibrary() async {
    try {
      final library = await _booksRepository.getLibrary();
      return library;
    } catch (e, st) {
      debugPrintStack(stackTrace: st);
      return [];
    }
  }

  Future<File?> getLocalFile(String id) async {
    try {
      final file = await _booksRepository.getLocalFile(id);
      return file;
    } catch (e, st) {
      debugPrintStack(stackTrace: st);
      return null;
    }
  }

  Future<UserLibrary> updateProgress({
    required String id,
    required double progress,
    int? currentPage,
    int? totalPages,
    Map<String, dynamic>? locator,
    bool syncToCloud = false,
  }) async {
    try {
      final updatedLibrary = await _booksRepository.updateProgress(
        id: id,
        currentPage: currentPage,
        totalPages: totalPages,
        locator: locator,
        syncToCloud: syncToCloud,
        progress: progress,
      );
      return updatedLibrary;
    } catch (e, st) {
      debugPrintStack(stackTrace: st);
      rethrow;
    }
  }

  Future<void> syncLibrary() async {
    try {
      await _booksRepository.syncLibrary();
    } catch (e, st) {
      debugPrintStack(stackTrace: st);
      rethrow;
    }
  }

  Future<UserLibrary> importBook({required File file}) async {
    try {
      return await _booksRepository.importBook(file: file);
    } catch (e, st) {
      debugPrintStack(stackTrace: st);
      rethrow;
    }
  }

  Future<void> uploadPendingImports() async {
    try {
      await _booksRepository.uploadPendingImports();
    } catch (e, st) {
      debugPrintStack(stackTrace: st);
    }
  }
}

final bookNotifierProvider = AsyncNotifierProvider<BooksNotifier, List<Book>>(
  BooksNotifier.new,
);
