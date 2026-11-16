// ignore_for_file: non_constant_identifier_names

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

class UserPreference {
  final String? user_id;
  final String? daily_goal;
  final bool daily_reminder;
  final DateTime? reminder_time;
  final bool is_premium;
  final String? premium_type;
  final DateTime? created_at;
  final DateTime? updated_at;
  final List<String> genre;
  final bool? isSpoilerGuard;

  const UserPreference({
    this.user_id,
    this.daily_goal,
    this.isSpoilerGuard = true,
    this.daily_reminder = true,
    this.reminder_time,
    this.is_premium = false,
    this.premium_type,
    this.created_at,
    this.updated_at,
    this.genre = const [],
  });

  Map<String, dynamic> toMap() {
    return {
      'user_id': user_id,
      'daily_goal': daily_goal,
      'daily_reminder': daily_reminder,
      'reminder_time': reminder_time?.millisecondsSinceEpoch.toString(),
      'is_premium': is_premium,
      'premium_type': premium_type,
      'created_at': created_at?.millisecondsSinceEpoch,
      'updated_at': updated_at?.millisecondsSinceEpoch,
      'genre': genre,
      'isSpoilerGuard': isSpoilerGuard,
    };
  }

  factory UserPreference.fromMap(Map<String, dynamic> map) {
    return UserPreference(
      user_id: map['user_id'] as String?,
      daily_goal: map['daily_goal']?.toString(),
      isSpoilerGuard: map['isSpoilerGuard'] as bool?,

      daily_reminder: map['daily_reminder'] as bool? ?? true,

      reminder_time: _parseDateTime(map['reminder_time']),

      is_premium: map['is_premium'] as bool? ?? false,

      premium_type: map['premium_type'] as String?,

      created_at: _parseDateTime(map['created_at']),

      updated_at: _parseDateTime(map['updated_at']),

      genre: map['genre'] != null ? List<String>.from(map['genre']) : const [],
    );
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value == null) return null;

    if (value is DateTime) {
      return value;
    }

    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }

    if (value is String) {
      // First, check if it is a Unix timestamp in milliseconds.
      final milliseconds = int.tryParse(value);

      if (milliseconds != null) {
        return DateTime.fromMillisecondsSinceEpoch(milliseconds);
      }

      // Otherwise, try parsing a standard date string.
      return DateTime.tryParse(value);
    }

    return null;
  }

  String toJson() => json.encode(toMap());

  factory UserPreference.fromJson(String source) {
    return UserPreference.fromMap(json.decode(source) as Map<String, dynamic>);
  }

  UserPreference copyWith({
    String? user_id,
    String? daily_goal,
    bool? daily_reminder,
    DateTime? reminder_time,
    bool? isSpoilerGuard,
    bool? is_premium,
    String? premium_type,
    DateTime? created_at,
    DateTime? updated_at,
    List<String>? genre,
    bool clearReminderTime = false,
    bool clearPremiumType = false,
  }) {
    return UserPreference(
      isSpoilerGuard: isSpoilerGuard ?? this.isSpoilerGuard,
      user_id: user_id ?? this.user_id,
      daily_goal: daily_goal ?? this.daily_goal,
      daily_reminder: daily_reminder ?? this.daily_reminder,
      reminder_time: clearReminderTime
          ? null
          : reminder_time ?? this.reminder_time,
      is_premium: is_premium ?? this.is_premium,
      premium_type: clearPremiumType ? null : premium_type ?? this.premium_type,
      created_at: created_at ?? this.created_at,
      updated_at: updated_at ?? this.updated_at,
      genre: genre ?? this.genre,
    );
  }
}
