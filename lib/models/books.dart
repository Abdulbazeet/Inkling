// ignore_for_file: public_member_api_docs, sort_constructors_first
import 'dart:convert';

class Book {
  // Common fields
  final String? title;
  final List<String>? authors;
  final String? description;
  final String? coverUrl;
  final List<String>? languages;
  final List<String>? subjects;

  // Publication details
  final int? firstPublishYear;
  final String? publishDate;
  final List<String>? publishers;
  final List<String>? isbn;
  final int? pageCount;
  final int? editionCount;

  // Gutendex-specific fields
  final int? gutenbergId;
  final List<String>? summaries;
  final List<String>? bookshelves;
  final bool? copyright;
  final String? mediaType;
  final int? downloadCount;
  final Map<String, String>? formats;

  // Open Library-specific fields
  final String? openLibraryWorkId;
  final String? openLibraryEditionId;
  final int? openLibraryCoverId;
  final double? ratingsAverage;

  // Internet Archive-specific fields
  final String? internetArchiveId;
  final String? internetArchiveUrl;
  final List<String>? archiveFormats;

  // Source information
  final String? source;

  const Book({
    this.title,
    this.authors,
    this.description,
    this.coverUrl,
    this.languages,
    this.subjects,
    this.firstPublishYear,
    this.publishDate,
    this.publishers,
    this.isbn,
    this.pageCount,
    this.editionCount,
    this.gutenbergId,
    this.summaries,
    this.bookshelves,
    this.copyright,
    this.mediaType,
    this.downloadCount,
    this.formats,
    this.openLibraryWorkId,
    this.openLibraryEditionId,
    this.openLibraryCoverId,
    this.ratingsAverage,
    this.internetArchiveId,
    this.internetArchiveUrl,
    this.archiveFormats,
    this.source,
  });

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'title': title,
      'authors': authors,
      'description': description,
      'coverUrl': coverUrl,
      'languages': languages,
      'subjects': subjects,
      'firstPublishYear': firstPublishYear,
      'publishDate': publishDate,
      'publishers': publishers,
      'isbn': isbn,
      'pageCount': pageCount,
      'editionCount': editionCount,
      'gutenbergId': gutenbergId,
      'summaries': summaries,
      'bookshelves': bookshelves,
      'copyright': copyright,
      'mediaType': mediaType,
      'downloadCount': downloadCount,
      'formats': formats,
      'openLibraryWorkId': openLibraryWorkId,
      'openLibraryEditionId': openLibraryEditionId,
      'openLibraryCoverId': openLibraryCoverId,
      'ratingsAverage': ratingsAverage,
      'internetArchiveId': internetArchiveId,
      'internetArchiveUrl': internetArchiveUrl,
      'archiveFormats': archiveFormats,
      'source': source,
    };
  }

  factory Book.fromMap(Map<String, dynamic> map) {
    return Book(
      title: map['title'] as String?,
      authors: (map['authors'] as List<dynamic>?)?.cast<String>(),
      description: map['description'] as String?,
      coverUrl: map['coverUrl'] as String?,
      languages: (map['languages'] as List<dynamic>?)?.cast<String>(),
      subjects: (map['subjects'] as List<dynamic>?)?.cast<String>(),
      firstPublishYear: map['firstPublishYear'] as int?,
      publishDate: map['publishDate'] as String?,
      publishers: (map['publishers'] as List<dynamic>?)?.cast<String>(),
      isbn: (map['isbn'] as List<dynamic>?)?.cast<String>(),
      pageCount: map['pageCount'] as int?,
      editionCount: map['editionCount'] as int?,
      gutenbergId: map['gutenbergId'] as int?,
      summaries: (map['summaries'] as List<dynamic>?)?.cast<String>(),
      bookshelves: (map['bookshelves'] as List<dynamic>?)?.cast<String>(),
      copyright: map['copyright'] as bool?,
      mediaType: map['mediaType'] as String?,
      downloadCount: map['downloadCount'] as int?,
      formats: (map['formats'] as Map<dynamic, dynamic>?)?.map(
        (key, value) => MapEntry(key as String, value as String),
      ),
      openLibraryWorkId: map['openLibraryWorkId'] as String?,
      openLibraryEditionId: map['openLibraryEditionId'] as String?,
      openLibraryCoverId: map['openLibraryCoverId'] as int?,
      ratingsAverage: (map['ratingsAverage'] as num?)?.toDouble(),
      internetArchiveId: map['internetArchiveId'] as String?,
      internetArchiveUrl: map['internetArchiveUrl'] as String?,
      archiveFormats: (map['archiveFormats'] as List<dynamic>?)?.cast<String>(),
      source: map['source'] as String?,
    );
  }

  String toJson() => json.encode(toMap());

  factory Book.fromJson(String source) =>
      Book.fromMap(json.decode(source) as Map<String, dynamic>);

  Book copyWith({
    String? title,
    List<String>? authors,
    String? description,
    String? coverUrl,
    List<String>? languages,
    List<String>? subjects,
    int? firstPublishYear,
    String? publishDate,
    List<String>? publishers,
    List<String>? isbn,
    int? pageCount,
    int? editionCount,
    int? gutenbergId,
    List<String>? summaries,
    List<String>? bookshelves,
    bool? copyright,
    String? mediaType,
    int? downloadCount,
    Map<String, String>? formats,
    String? openLibraryWorkId,
    String? openLibraryEditionId,
    int? openLibraryCoverId,
    double? ratingsAverage,
    String? internetArchiveId,
    String? internetArchiveUrl,
    List<String>? archiveFormats,
    String? source,
  }) {
    return Book(
      title: title ?? this.title,
      authors: authors ?? this.authors,
      description: description ?? this.description,
      coverUrl: coverUrl ?? this.coverUrl,
      languages: languages ?? this.languages,
      subjects: subjects ?? this.subjects,
      firstPublishYear: firstPublishYear ?? this.firstPublishYear,
      publishDate: publishDate ?? this.publishDate,
      publishers: publishers ?? this.publishers,
      isbn: isbn ?? this.isbn,
      pageCount: pageCount ?? this.pageCount,
      editionCount: editionCount ?? this.editionCount,
      gutenbergId: gutenbergId ?? this.gutenbergId,
      summaries: summaries ?? this.summaries,
      bookshelves: bookshelves ?? this.bookshelves,
      copyright: copyright ?? this.copyright,
      mediaType: mediaType ?? this.mediaType,
      downloadCount: downloadCount ?? this.downloadCount,
      formats: formats ?? this.formats,
      openLibraryWorkId: openLibraryWorkId ?? this.openLibraryWorkId,
      openLibraryEditionId: openLibraryEditionId ?? this.openLibraryEditionId,
      openLibraryCoverId: openLibraryCoverId ?? this.openLibraryCoverId,
      ratingsAverage: ratingsAverage ?? this.ratingsAverage,
      internetArchiveId: internetArchiveId ?? this.internetArchiveId,
      internetArchiveUrl: internetArchiveUrl ?? this.internetArchiveUrl,
      archiveFormats: archiveFormats ?? this.archiveFormats,
      source: source ?? this.source,
    );
  }
}
