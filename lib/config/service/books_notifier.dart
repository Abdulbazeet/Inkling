import 'dart:async';

import 'package:book/config/service/books_repository.dart';
import 'package:book/models/books.dart';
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

  Future<List<Book>> searchBooks({required String title}) async {
    state = const AsyncValue.loading();
    try {
      final books = await _booksRepository.searchBook(title: title);
      state = AsyncValue.data(books);
      return books;
    } catch (e, st) {
      debugPrintStack(stackTrace: st);

      state = AsyncValue.error(e, st);
      return [];
    }
  }

  Future<bool> getDownloadLink({
    required String title,
    required List<String> authors,
  }) async {
    try {
      final link = await _booksRepository.hasEpubDownload(
        authors: authors,
        title: title,
        //  bookId: bookId,
      );
      return link;
    } catch (e, st) {
      debugPrintStack(stackTrace: st);
      return false;
    }
  }
}

final bookNotifierProvider = AsyncNotifierProvider<BooksNotifier, List<Book>>(
  BooksNotifier.new,
);
