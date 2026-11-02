import 'dart:convert';

// ignore_for_file: public_member_api_docs, sort_constructors_first
class ReadingDay {
  final String bookId;
  final int? seconds;
  final DateTime? lastRead;
  final String date;

  ReadingDay({
    required this.bookId,
    this.seconds = 0,
    this.lastRead,
    required this.date,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'bookId': bookId,
      'seconds': seconds,
      'lastRead': lastRead?.millisecondsSinceEpoch,
      'date': date,
    };
  }

  factory ReadingDay.fromMap(Map<String, dynamic> map) {
    return ReadingDay(
      bookId: map['bookId'] as String,
      seconds: map['seconds'] != null ? map['seconds'] as int : null,
      lastRead: map['lastRead'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['lastRead'] as int)
          : null,
      date: map['date'] as String,
    );
  }

  String toJson() => json.encode(toMap());

  factory ReadingDay.fromJson(String source) =>
      ReadingDay.fromMap(json.decode(source) as Map<String, dynamic>);

  ReadingDay copyWith({
    String? bookId,
    int? seconds,
    DateTime? lastRead,
    String? date,
  }) {
    return ReadingDay(
      bookId: bookId ?? this.bookId,
      seconds: seconds ?? this.seconds,
      lastRead: lastRead ?? this.lastRead,
      date: date ?? this.date,
    );
  }
}
