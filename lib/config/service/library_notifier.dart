import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inkling/config/service/books_repository.dart';
import 'package:inkling/models/user_library.dart';

class LibraryNotifier extends AsyncNotifier<List<UserLibrary>> {
  BooksRepository get _repository => ref.read(booksRepositoryProvider);

  @override
  Future<List<UserLibrary>> build() => _repository.getLibrary();

  Future<void> refresh() async {
    try {
      await _repository.syncLibrary();
      state = AsyncData(await _repository.getLibrary());
    } catch (_) {}
  }

  Future<UserLibrary> updateProgress({
    required String id,
    required double progress,
    int? currentPage,
    int? totalPages,
    Map<String, dynamic>? locator,
    bool syncToCloud = false,
  }) async {
    final updated = await _repository.updateProgress(
      id: id,
      progress: progress,
      currentPage: currentPage,
      totalPages: totalPages,
      locator: locator,
      syncToCloud: syncToCloud,
    );

    upsert(updated);
    return updated;
  }

  /// Adds a book to the in-memory list, or replaces it if it is already there.
  void upsert(UserLibrary entry) {
    final next = [...(state.value ?? <UserLibrary>[])];
    final index = next.indexWhere((book) => book.id == entry.id);

    if (index == -1) {
      next.add(entry);
    } else {
      next[index] = entry;
    }

    state = AsyncData(next);
  }

  Future<void> removeBooks(Set<String> ids) async {
    await _repository.deleteBooks(ids);

    state = AsyncData([
      for (final book in state.value ?? <UserLibrary>[])
        if (!ids.contains(book.id)) book,
    ]);
  }
}

final libraryProvider =
    AsyncNotifierProvider<LibraryNotifier, List<UserLibrary>>(
      LibraryNotifier.new,
    );
