import 'dart:convert';

// ignore_for_file: public_member_api_docs, sort_constructors_first
class UserPreference {
  final String? user_id;
  final String? daily_goal;
  bool? daily_reminder = true;
  final DateTime? reminder_time;
  final bool is_premium = false;
  final String? premium_type;
  final DateTime? created_at;
  final DateTime? updated_at;
  List<String>? genre = [];
  UserPreference({
    this.user_id,
    this.daily_goal,
    this.daily_reminder,
    this.reminder_time,
    this.premium_type,
    this.created_at,
    this.updated_at,
    this.genre,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'user_id': user_id,
      'daily_goal': daily_goal,
      'reminder_time': reminder_time?.toUtc().toIso8601String(),
      'premium_type': premium_type,
      'created_at': created_at?.toUtc().toIso8601String(),
      'updated_at': updated_at?.toUtc().toIso8601String(),
      'genre': genre,
    };
  }

  factory UserPreference.fromMap(Map<String, dynamic> map) {
    return UserPreference(
      user_id: map['user_id'] != null ? map['user_id'] as String : null,
      daily_goal: map['daily_goal'] != null
          ? map['daily_goal'] as String
          : null,

      premium_type: map['premium_type'] != null
          ? map['premium_type'] as String
          : null,
      created_at: map['created_at'] != null
          ? parseDateTime(map['created_at'])
          : null,
      updated_at: map['updated_at'] != null
          ? parseDateTime(map['updated_at'])
          : null,
      reminder_time: map['reminder_time'] != null
          ? parseDateTime(map['reminder_time'])
          : null,
      genre: List<String>.from(map['genre'] ?? []),
    );
  }

  String toJson() => json.encode(toMap());

  factory UserPreference.fromJson(String source) =>
      UserPreference.fromMap(json.decode(source) as Map<String, dynamic>);

  UserPreference copyWith({
    String? user_id,
    String? daily_goal,
    bool? daily_reminder,
    DateTime? reminder_time,
    String? premium_type,
    DateTime? created_at,
    DateTime? updated_at,
    List<String>? genre,
  }) {
    return UserPreference(
      user_id: user_id ?? this.user_id,
      daily_goal: daily_goal ?? this.daily_goal,
      daily_reminder: daily_reminder ?? this.daily_reminder,
      reminder_time: reminder_time ?? this.reminder_time,
      premium_type: premium_type ?? this.premium_type,
      created_at: created_at ?? this.created_at,
      updated_at: updated_at ?? this.updated_at,
      genre: genre ?? this.genre,
    );
  }

  //
  static DateTime parseDateTime(dynamic value) {
    if (value is int) {
      return DateTime.fromMillisecondsSinceEpoch(value);
    }

    if (value is String) {
      final parsed = DateTime.tryParse(value);

      if (parsed != null) {
        return parsed;
      }

      final milliseconds = int.tryParse(value);
      if (milliseconds != null) {
        return DateTime.fromMillisecondsSinceEpoch(milliseconds);
      }
    }

    throw FormatException('Invalid date value: $value');
  }
}
