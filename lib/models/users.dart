import 'dart:convert';

// ignore_for_file: public_member_api_docs, sort_constructors_first
class Users {
  final String? id;
  final String? email;
  final String? password_hash;
  final DateTime? created_at;
  final DateTime? deleted_at;
  final String? access_token;
  final String? refresh_token;
  Users({
    this.id,
    this.email,
    this.password_hash,
    this.created_at,
    this.deleted_at,
    this.access_token,
    this.refresh_token,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'id': id,
      'email': email,
      'password_hash': password_hash,
      'created_at': created_at?.millisecondsSinceEpoch,
      'deleted_at': deleted_at?.millisecondsSinceEpoch,
      'access_token': access_token,
      'refresh_token': refresh_token,
    };
  }

  factory Users.fromMap(Map<String, dynamic> map) {
    return Users(
      id: map['id'] != null ? map['id'] as String : null,
      email: map['email'] != null ? map['email'] as String : null,
      password_hash: map['password_hash'] != null
          ? map['password_hash'] as String
          : null,
      created_at: map['created_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int)
          : null,
      deleted_at: map['deleted_at'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['deleted_at'] as int)
          : null,
      access_token: map['access_token'] != null
          ? map['access_token'] as String
          : null,
      refresh_token: map['refresh_token'] != null
          ? map['refresh_token'] as String
          : null,
    );
  }

  String toJson() => json.encode(toMap());

  factory Users.fromJson(String source) =>
      Users.fromMap(json.decode(source) as Map<String, dynamic>);

  Users copyWith({
    String? id,
    String? email,
    String? password_hash,
    DateTime? created_at,
    DateTime? deleted_at,
    String? access_token,
    String? refresh_token,
  }) {
    return Users(
      id: id ?? this.id,
      email: email ?? this.email,
      password_hash: password_hash ?? this.password_hash,
      created_at: created_at ?? this.created_at,
      deleted_at: deleted_at ?? this.deleted_at,
      access_token: access_token ?? this.access_token,
      refresh_token: refresh_token ?? this.refresh_token,
    );
  }
}
