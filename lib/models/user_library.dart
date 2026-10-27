import 'package:book/models/books.dart';

const Object _notProvided = Object();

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
    Object? totalPages = _notProvided,
    double? progress,
    Object? locator = _notProvided,
    DateTime? dateAdded,
    Object? lastReadAt = _notProvided,
  }) {
    return UserLibrary(
      id: id ?? this.id,
      book: book ?? this.book,
      downloadUrl: downloadUrl ?? this.downloadUrl,
      localFilePath: localFilePath ?? this.localFilePath,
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
    );
  }

  /// Full map for local cache. Includes the device-specific file path.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'book': book.toMap(),
      'downloadUrl': downloadUrl,
      'localFilePath': localFilePath,
      'currentPage': currentPage,
      'totalPages': totalPages,
      'progress': progress,
      'locator': locator,
      'dateAdded': dateAdded.toIso8601String(),
      'lastReadAt': lastReadAt?.toIso8601String(),
    };
  }

  /// Map for Firestore. Never sync a device-specific file path.
  Map<String, dynamic> toFirestoreMap() {
    final map = toMap();
    map.remove('localFilePath');
    return map;
  }

  factory UserLibrary.fromMap(Map<String, dynamic> map) {
    DateTime? parseDate(dynamic value) {
      if (value is DateTime) return value;
      if (value is String) return DateTime.tryParse(value);
      return null;
    }

    final rawBook = map['book'];

    return UserLibrary(
      id: map['id'] as String,
      book: Book.fromMap(Map<String, dynamic>.from(rawBook as Map)),
      downloadUrl: map['downloadUrl'] as String? ?? '',
      localFilePath: map['localFilePath'] as String? ?? '',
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
