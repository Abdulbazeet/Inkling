import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inkling/config/service/streaks_repository.dart';
import 'package:inkling/models/streak.dart';

class StreaksNotifier extends AsyncNotifier<StreakStats> {
  @override
  Future<StreakStats> build() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return StreakStats();
    return ref.read(streaksRepositoryProvider).getStreak(uid);
  }

  Future<void> goalReached() async {
    final current = await future;
    final today = DateTime.now().toIso8601String().substring(0, 10);
    if (current.lastActiveDate == today) return;

    final uid = FirebaseAuth.instance.currentUser!.uid;
    try {
      state = AsyncData(
        await ref.read(streaksRepositoryProvider).saveStreak(uid),
      );
    } catch (_) {}
  }
}

final streaksProvider = AsyncNotifierProvider<StreaksNotifier, StreakStats>(
  StreaksNotifier.new,
);
