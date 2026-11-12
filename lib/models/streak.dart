import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

class StreakStats {
  final int currentStreak;
  final int longestStreak;
  final String? lastActiveDate;
  final DateTime? updatedAt;

  StreakStats({
    this.currentStreak = 0,
    this.longestStreak = 0,
    this.lastActiveDate,
    this.updatedAt,
  });

  int get displayStreak {
    if (lastActiveDate == null) return 0;
    final now = DateTime.now();
    final today = now.toIso8601String().substring(0, 10);
    final yesterday = DateTime(
      now.year,
      now.month,
      now.day - 1,
    ).toIso8601String().substring(0, 10);
    return lastActiveDate == today || lastActiveDate == yesterday
        ? currentStreak
        : 0;
  }

  String toJson() => json.encode({
    'currentStreak': currentStreak,
    'longestStreak': longestStreak,
    'lastActiveDate': lastActiveDate,
    'updatedAt': updatedAt?.millisecondsSinceEpoch,
  });

  factory StreakStats.fromJson(String source) =>
      StreakStats.fromMap(json.decode(source) as Map<String, dynamic>);

  factory StreakStats.fromMap(Map<String, dynamic>? map) {
    if (map == null) return StreakStats();
    return StreakStats(
      currentStreak: (map['currentStreak'] as int?) ?? 0,
      longestStreak: (map['longestStreak'] as int?) ?? 0,
      lastActiveDate: map['lastActiveDate'] as String?,
      updatedAt: map['updatedAt'] is Timestamp
          ? (map['updatedAt'] as Timestamp).toDate()
          : map['updatedAt'] is int
          ? DateTime.fromMillisecondsSinceEpoch(map['updatedAt'] as int)
          : null,
    );
  }
}
