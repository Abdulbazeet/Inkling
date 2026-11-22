import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inkling/config/service/books_notifier.dart';
import 'package:inkling/config/service/library_notifier.dart';

final pendingUploadsProvider = Provider<void>((ref) {
  var disposed = false;
  var running = false;

  Future<void> flush() async {
    if (running) return;
    running = true;
    try {
      final books = await ref.read(libraryProvider.future);
      if (!books.any((b) => b.pendingUpload)) return;

      await ref.read(bookNotifierProvider.notifier).uploadPendingImports();
      if (!disposed) ref.invalidate(libraryProvider);
    } catch (_) {
      // Still offline or failed: stays pending, retried on next trigger.
    } finally {
      running = false;
    }
  }

  final sub = Connectivity().onConnectivityChanged.listen((results) {
    if (results.any((r) => r != ConnectivityResult.none)) flush();
  });

  ref.onDispose(() {
    disposed = true;
    sub.cancel();
  });

  flush(); // once on app launch
});
