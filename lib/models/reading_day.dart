import 'dart:convert';

// ignore_for_file: public_member_api_docs, sort_constructors_first
class ReadngDay {
  final String? bookId;
  final int? seconds;
  final DateTime? lastRead;
  final int? seondsByBook;
  final int? currentPage;
  final bool? goalReached;
  final bool? goalReachedByBook;
  ReadngDay({
    this.bookId,
    this.seconds,
    this.lastRead,
    this.seondsByBook,
    this.currentPage,
    this.goalReached,
    this.goalReachedByBook,
  });


  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'bookId': bookId,
      'seconds': seconds,
      'lastRead': lastRead?.millisecondsSinceEpoch,
      'seondsByBook': seondsByBook,
      'currentPage': currentPage,
      'goalReached': goalReached,
      'goalReachedByBook': goalReachedByBook,
    };
  }

  factory ReadngDay.fromMap(Map<String, dynamic> map) {
    return ReadngDay(
      bookId: map['bookId'] != null ? map['bookId'] as String : null,
      seconds: map['seconds'] != null ? map['seconds'] as int : null,
      lastRead: map['lastRead'] != null ? DateTime.fromMillisecondsSinceEpoch(map['lastRead'] as int) : null,
      seondsByBook: map['seondsByBook'] != null ? map['seondsByBook'] as int : null,
      currentPage: map['currentPage'] != null ? map['currentPage'] as int : null,
      goalReached: map['goalReached'] != null ? map['goalReached'] as bool : null,
      goalReachedByBook: map['goalReachedByBook'] != null ? map['goalReachedByBook'] as bool : null,
    );
  }

  String toJson() => json.encode(toMap());

  factory ReadngDay.fromJson(String source) => ReadngDay.fromMap(json.decode(source) as Map<String, dynamic>);

  ReadngDay copyWith({
    String? bookId,
    int? seconds,
    DateTime? lastRead,
    int? seondsByBook,
    int? currentPage,
    bool? goalReached,
    bool? goalReachedByBook,
  }) {
    return ReadngDay(
      bookId: bookId ?? this.bookId,
      seconds: seconds ?? this.seconds,
      lastRead: lastRead ?? this.lastRead,
      seondsByBook: seondsByBook ?? this.seondsByBook,
      currentPage: currentPage ?? this.currentPage,
      goalReached: goalReached ?? this.goalReached,
      goalReachedByBook: goalReachedByBook ?? this.goalReachedByBook,
    );
  }
}
