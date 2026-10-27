import 'package:book/models/books.dart';

class UserLibrary {
  final String id;
  final Book book;
  final String downloadUrl;
  final String localFilePath;
  final int currentPage;
  final int? totalPages;
  final double progress;
  final Map<String, dynamic>? locator;
  final DateTime dateAdded;
  final DateTime? lastReadAt;

  const UserLibrary({
    required this.id,
    required this.book,
    required this.downloadUrl,
    required this.localFilePath,
    this.currentPage = 0,
    this.totalPages,
    this.progress = 0.0,
    this.locator,
    required this.dateAdded,
    this.lastReadAt,
  });

  bool get isFinished => progress >= 1.0;

  bool get hasStartedReading => progress > 0.0;

  UserLibrary copyWith({
    String? id,
    Book? book,
    String? downloadUrl,
    String? localFilePath,
    int? currentPage,
    int? totalPages,
    double? progress,
    Map<String, dynamic>? locator,
    DateTime? dateAdded,
    DateTime? lastReadAt,
  }) {
    return UserLibrary(
      id: id ?? this.id,
      book: book ?? this.book,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      localFilePath: localFilePath ?? this.localFilePath,
      currentPage: currentPage ?? this.currentPage,
      totalPages: totalPages ?? this.totalPages,
      progress: (progress ?? this.progress).clamp(0.0, 1.0).toDouble(),
      locator: locator ?? this.locator,
      dateAdded: dateAdded ?? this.dateAdded,
      lastReadAt: lastReadAt ?? this.lastReadAt,
    );
  }

  /// Converts the model to a map for Firestore or local storage.
  /// localFilePath is excluded because it is device-specific.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'book': book.toMap(),
      'downloadUrl': downloadUrl,
      'currentPage': currentPage,
      'totalPages': totalPages,
      'progress': progress,
      'locator': locator,
      'dateAdded': dateAdded.toIso8601String(),
      'lastReadAt': lastReadAt?.toIso8601String(),
    };
  }

  factory UserLibrary.fromMap(
    Map<String, dynamic> map, {
    required String localFilePath,
  }) {
    DateTime? parseDate(dynamic value) {
      if (value == null) return null;

      if (value is String) {
        return DateTime.tryParse(value);
      }

      if (value is DateTime) {
        return value;
      }

      return null;
    }

    return UserLibrary(
      id: map['id'] as String,
      book: Book.fromMap(Map<String, dynamic>.from(map['book'] as Map)),
      downloadUrl: map['downloadUrl'] as String,
      localFilePath: localFilePath,
      currentPage: (map['currentPage'] as num?)?.toInt() ?? 0,
      totalPages: (map['totalPages'] as num?)?.toInt(),
      progress: ((map['progress'] as num?)?.toDouble() ?? 0.0)
          .clamp(0.0, 1.0)
          .toDouble(),
      locator: map['locator'] == null
          ? null
          : Map<String, dynamic>.from(map['locator'] as Map),
      dateAdded: parseDate(map['dateAdded']) ?? DateTime.now(),
      lastReadAt: parseDate(map['lastReadAt']),
    );
  }
}
