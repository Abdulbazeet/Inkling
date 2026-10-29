import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Download progress keyed by download URL.
///
/// - key missing        -> not downloading
/// - value 0.0 to 1.0   -> downloading, progress known
/// - value null         -> downloading, total size unknown
class DownloadProgressNotifier extends Notifier<Map<String, double?>> {
  @override
  Map<String, double?> build() => {};

  void setProgress(String key, int received, int total) {
    // Dio reports total = -1 when the server sends no Content-Length.
    final value = total > 0 ? received / total : null;
    final current = state[key];

    // Dio reports very often. Skip updates smaller than 1% so the UI
    // is not rebuilt hundreds of times per second.
    if (state.containsKey(key) &&
        value != null &&
        current != null &&
        value < 1 &&
        (value - current).abs() < 0.01) {
      return;
    }

    state = {...state, key: value};
  }

  void clear(String key) {
    final next = {...state};
    next.remove(key);
    state = next;
  }
}

final downloadProgressProvider =
    NotifierProvider<DownloadProgressNotifier, Map<String, double?>>(
      DownloadProgressNotifier.new,
    );
