import 'dart:convert';

import 'package:inkling/models/books.dart';

const Object _notProvided = Object();

/// The whole library as stored under CacheKeys.library.
/// [userId] is the owner's uid. null means a guest library.
/// e
enum Source { online, import }

class Library {
  final String? userId;
  final List<UserLibrary> books;

  const Library({this.userId, this.books = const []});

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'books': books.map((book) => book.toMap()).toList(),
    };
  }

  factory Library.fromMap(Map<String, dynamic> map) {
    final rawBooks = map['books'] as List<dynamic>? ?? [];

    return Library(
      userId: map['userId'] as String?,
      books: rawBooks
          .map(
            (item) =>
                UserLibrary.fromMap(Map<String, dynamic>.from(item as Map)),
          )
          .toList(),
    );
  }

  String toJson() => jsonEncode(toMap());

  factory Library.fromJson(String source) {
    return Library.fromMap(
      Map<String, dynamic>.from(jsonDecode(source) as Map),
    );
  }

  Library copyWith({Object? userId = _notProvided, List<UserLibrary>? books}) {
    return Library(
      userId: identical(userId, _notProvided) ? this.userId : userId as String?,
      books: books ?? this.books,
    );
  }

  UserLibrary? findBook(String id) {
    for (final book in books) {
      if (book.id == id) return book;
    }
    return null;
  }

  Library addOrUpdateBook(UserLibrary book) {
    final updatedBooks = List<UserLibrary>.from(books);
    final index = updatedBooks.indexWhere((item) => item.id == book.id);

    if (index == -1) {
      updatedBooks.add(book);
    } else {
      updatedBooks[index] = book;
    }

    return copyWith(books: updatedBooks);
  }
}

/// One book in a user's library.
/// [id] is the Project Gutenberg ID (as a string). It is the Firestore
/// document suffix ({uid}_{id}) and the EPUB file name ({id}.epub).
class UserLibrary {
  final String id;
  final Book book;
  final String downloadUrl;
  final int currentPage;
  final int? totalPages;
  final double progress;
  final Map<String, dynamic>? locator;
  final Source? source;
  final DateTime dateAdded;
  final DateTime? lastReadAt;
  final bool pendingUpload;

  const UserLibrary({
    this.source = Source.online,

    required this.id,
    required this.book,
    required this.downloadUrl,
    this.currentPage = 0,
    this.totalPages,
    this.progress = 0.0,
    this.locator,
    required this.dateAdded,
    this.lastReadAt,
    this.pendingUpload = false,
  });

  bool get isFinished => progress >= 1.0;

  UserLibrary copyWith({
    String? id,
    Source? source,
    Book? book,
    String? downloadUrl,
    int? currentPage,
    Object? totalPages = _notProvided,
    double? progress,
    Object? locator = _notProvided,
    DateTime? dateAdded,
    Object? lastReadAt = _notProvided,
    bool? pendingUpload,
  }) {
    return UserLibrary(
      id: id ?? this.id,
      book: book ?? this.book,
      source: source ?? this.source,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      currentPage: currentPage ?? this.currentPage,
      totalPages: identical(totalPages, _notProvided)
          ? this.totalPages
          : totalPages as int?,
      progress: (progress ?? this.progress).clamp(0.0, 1.0).toDouble(),
      locator: identical(locator, _notProvided)
          ? this.locator
          : locator as Map<String, dynamic>?,
      dateAdded: dateAdded ?? this.dateAdded,
      lastReadAt: identical(lastReadAt, _notProvided)
          ? this.lastReadAt
          : lastReadAt as DateTime?,
      pendingUpload: pendingUpload ?? this.pendingUpload,
    );
  }

  /// Used for both the cache and Firestore. Dates are ISO 8601 strings.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'book': book.toMap(),
      'downloadUrl': downloadUrl,
      'currentPage': currentPage,
      'source': source?.name,
      'totalPages': totalPages,
      'progress': progress,
      'locator': locator,
      'dateAdded': dateAdded.toIso8601String(),
      'lastReadAt': lastReadAt?.toIso8601String(),
      'pendingUpload': pendingUpload,
    };
  }

  factory UserLibrary.fromMap(Map<String, dynamic> map) {
    DateTime? parseDate(dynamic value) {
      if (value is DateTime) return value;
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    return UserLibrary(
      id: map['id'] as String,
      book: Book.fromMap(Map<String, dynamic>.from(map['book'] as Map)),
      downloadUrl: map['downloadUrl'] as String? ?? '',
      currentPage: (map['currentPage'] as num?)?.toInt() ?? 0,
      source: map['source'] == null
          ? Source.online
          : Source.values.firstWhere(
              (e) => e.name == map['source'],
              orElse: () => Source.online,
            ),
      totalPages: (map['totalPages'] as num?)?.toInt(),
      progress: ((map['progress'] as num?)?.toDouble() ?? 0.0)
          .clamp(0.0, 1.0)
          .toDouble(),
      locator: map['locator'] == null
          ? null
          : Map<String, dynamic>.from(map['locator'] as Map),
      dateAdded: parseDate(map['dateAdded']) ?? DateTime.now(),
      lastReadAt: parseDate(map['lastReadAt']),
      pendingUpload: map['pendingUpload'] as bool? ?? false,
    );
  }
}
