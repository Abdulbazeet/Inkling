import 'package:flutter_riverpod/flutter_riverpod.dart';


class DownloadProgressNotifier extends Notifier<Map<String, double?>> {
  @override
  Map<String, double?> build() => {};

  void setProgress(String key, int received, int total) {
    final value = total > 0 ? received / total : null;
    final current = state[key];

  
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
