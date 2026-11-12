import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inkling/models/streak.dart';
import 'package:intl/intl.dart';
import 'package:inkling/config/service/cache_repository.dart';
import 'package:inkling/config/service/cache_keys.dart';

class StreaksRepository {
  final FirebaseFirestore _firestore;
  final CacheRepository _cache;

  StreaksRepository(this._firestore, this._cache);

  Future<StreakStats> saveStreak(String uid) async {
    final now = DateTime.now();
    final today = now.toIso8601String().substring(0, 10);
    final yesterday = DateTime(
      now.year,
      now.month,
      now.day - 1,
    ).toIso8601String().substring(0, 10);
    final ref = _firestore.collection('streaks').doc(uid);

    final saved = await _firestore.runTransaction<StreakStats>((tx) async {
      final stats = StreakStats.fromMap((await tx.get(ref)).data());
      if (stats.lastActiveDate == today) return stats;

      final next = stats.lastActiveDate == yesterday
          ? stats.currentStreak + 1
          : 1;
      final longest = next > stats.longestStreak ? next : stats.longestStreak;

      tx.set(ref, {
        'currentStreak': next,
        'longestStreak': longest,
        'lastActiveDate': today,
        'updatedAt': FieldValue.serverTimestamp(),
      });

      return StreakStats(
        currentStreak: next,
        longestStreak: longest,
        lastActiveDate: today,
        updatedAt: now,
      );
    });

    await _cache.save(CacheKeys.streakStats, saved.toJson());
    return saved;
  }

  Future<StreakStats> getStreak(String uid) async {
    try {
      final snapshot = await _firestore.collection('streaks').doc(uid).get();
      final stats = StreakStats.fromMap(snapshot.data());
      await _cache.save(CacheKeys.streakStats, stats.toJson());
      return stats;
    } catch (_) {
      final cached = await _cache.get(CacheKeys.streakStats);
      return cached == null ? StreakStats() : StreakStats.fromJson(cached);
    }
  }
}

final streaksRepositoryProvider = Provider<StreaksRepository>((ref) {
  return StreaksRepository(
    FirebaseFirestore.instance,
    ref.read(cacheRepositoryProvider),
  );
});
