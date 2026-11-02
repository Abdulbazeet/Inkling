import 'dart:async';
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inkling/config/service/cache_keys.dart';
import 'package:inkling/config/service/cache_repository.dart';
import 'package:inkling/models/reading_day.dart';

class ReadingRepository {
  final CacheRepository _cacheRepository;

  ReadingRepository(this._cacheRepository);

  Future<void> _queue = Future.value();

  Future<T> _serialized<T>(Future<T> Function() action) {
    final result = _queue.then((_) => action());
    _queue = result.then((_) {}, onError: (_) {});
    return result;
  }

  Future<void> addSeconds({
    required String bookId,
    required int seconds,
    int cloudSeconds = 0,
  }) async {
    final user = FirebaseAuth.instance.currentUser;
    final now = DateTime.now();
    final date = now.toIso8601String().substring(0, 10);
    final oldest = now
        .subtract(const Duration(days: 60))
        .toIso8601String()
        .substring(0, 10);

    if (seconds > 0) {
      await _serialized(() async {
        final cached = await _cacheRepository.get(CacheKeys.readingDay);

        final days = [
          if (cached != null)
            for (final item in jsonDecode(cached) as List)
              ReadingDay.fromMap(Map<String, dynamic>.from(item as Map)),
        ];

        final index = days.indexWhere(
          (day) => day.date == date && day.bookId == bookId,
        );

        if (index == -1) {
          days.add(
            ReadingDay(
              bookId: bookId,
              date: date,
              seconds: seconds,
              lastRead: now,
            ),
          );
        } else {
          days[index] = days[index].copyWith(
            seconds: days[index].seconds! + seconds,
            lastRead: now,
          );
        }

        days.removeWhere((day) => day.date.compareTo(oldest) < 0);

        await _cacheRepository.save(
          CacheKeys.readingDay,
          jsonEncode([for (final day in days) day.toMap()]),
        );
      });
    }

    if (user != null && cloudSeconds > 0) {
      unawaited(
        FirebaseFirestore.instance
            .collection('reading_days')
            .doc('${user.uid}_${date}_$bookId')
            .set({
              'userId': user.uid,
              'bookId': bookId,
              'date': date,
              'lastRead': now.millisecondsSinceEpoch,
              'seconds': FieldValue.increment(cloudSeconds),
            }, SetOptions(merge: true))
            .catchError((_) {}),
      );
    }
  }

  Future<int> todaySeconds() async {
    final cached = await _cacheRepository.get(CacheKeys.readingDay);
    if (cached == null) return 0;

    final date = DateTime.now().toIso8601String().substring(0, 10);

    return [
          for (final item in jsonDecode(cached) as List)
            ReadingDay.fromMap(Map<String, dynamic>.from(item as Map)),
        ]
        .where((day) => day.date == date)
        .fold<int>(0, (a, day) => a + day.seconds!.toInt());
  }
  Future<Map<String, int>> secondsByDate() async {
    final cached = await _cacheRepository.get(CacheKeys.readingDay);
    if (cached == null) return {};

    final totals = <String, int>{};

    for (final item in jsonDecode(cached) as List) {
      final day = ReadingDay.fromMap(Map<String, dynamic>.from(item as Map));
      totals[day.date] = (totals[day.date] ?? 0) + (day.seconds ?? 0);
    }

    return totals;
  }
  Future<void> syncReadingDays() async {
  final user = FirebaseAuth.instance.currentUser;
  if (user == null) return;

  final oldest = DateTime.now()
      .subtract(const Duration(days: 60))
      .toIso8601String()
      .substring(0, 10);

  final snapshot = await FirebaseFirestore.instance
      .collection('reading_days')
      .where('userId', isEqualTo: user.uid)
      .where('date', isGreaterThanOrEqualTo: oldest)
      .get();

  await _serialized(() async {
    final cached = await _cacheRepository.get(CacheKeys.readingDay);

    final merged = {
      if (cached != null)
        for (final item in jsonDecode(cached) as List)
          ...() {
            final day = ReadingDay.fromMap(Map<String, dynamic>.from(item as Map));
            return {'${day.date}_${day.bookId}': day};
          }(),
    };

    for (final doc in snapshot.docs) {
      final remote = ReadingDay.fromMap(doc.data());
      final key = '${remote.date}_${remote.bookId}';
      final mine = merged[key];

      if (mine == null || remote.seconds! > mine.seconds!.toInt()) merged[key] = remote;
    }

    await _cacheRepository.save(
      CacheKeys.readingDay,
      jsonEncode([for (final day in merged.values) day.toMap()]),
    );
  });
}
}

final readingRepositoryProvider = Provider<ReadingRepository>((ref) {
  return ReadingRepository(ref.read(cacheRepositoryProvider));
});
