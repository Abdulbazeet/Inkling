import 'dart:convert';

// ignore_for_file: public_member_api_docs, sort_constructors_first
class UserPreference {
  final String? user_id;
  final String? daily_goal;
  final bool daily_reminder = false;
  final DateTime? reminder_time;
  final bool is_premium = false;
  final String? premium_type;
  final DateTime created_at;
  final DateTime updated_at;
  final List<String> genre;
  UserPreference({
    this.user_id,
    this.daily_goal,
    this.reminder_time,
    this.premium_type,
    required this.created_at,
    required this.updated_at,
    required this.genre,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'user_id': user_id,
      'daily_goal': daily_goal,
      'reminder_time': reminder_time?.millisecondsSinceEpoch,
      'premium_type': premium_type,
      'created_at': created_at.millisecondsSinceEpoch,
      'updated_at': updated_at.millisecondsSinceEpoch,
      'genre': genre,
    };
  }

  factory UserPreference.fromMap(Map<String, dynamic> map) {
    return UserPreference(
      user_id: map['user_id'] != null ? map['user_id'] as String : null,
      daily_goal: map['daily_goal'] != null
          ? map['daily_goal'] as String
          : null,
      reminder_time: map['reminder_time'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['reminder_time'] as int)
          : null,
      premium_type: map['premium_type'] != null
          ? map['premium_type'] as String
          : null,
      created_at: DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int),
      updated_at: DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int),
      genre: List<String>.from((map['genre'] as List<String>)),
    );
  }

  String toJson() => json.encode(toMap());

  factory UserPreference.fromJson(String source) =>
      UserPreference.fromMap(json.decode(source) as Map<String, dynamic>);

  UserPreference copyWith({
    String? user_id,
    String? daily_goal,
    DateTime? reminder_time,
    String? premium_type,
    DateTime? created_at,
    DateTime? updated_at,
    List<String>? genre,
  }) {
    return UserPreference(
      user_id: user_id ?? this.user_id,
      daily_goal: daily_goal ?? this.daily_goal,
      reminder_time: reminder_time ?? this.reminder_time,
      premium_type: premium_type ?? this.premium_type,
      created_at: created_at ?? this.created_at,
      updated_at: updated_at ?? this.updated_at,
      genre: genre ?? this.genre,
    );
  }
}
