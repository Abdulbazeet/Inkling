/// Open Library has no genre field. Its `subject` list mixes genres with
/// themes, places, people and form tags, so we pick the genre-like ones.
///
/// Order of results:
///   1. tags written as "genre:xyz" (the most reliable ones)
///   2. unprefixed tags that match the known-genre list or look like one
/// Every other prefixed tag (form:, place:, person:, time:, ...) is ignored.
List<String> extractGenres(List<String>? subjects, {int max = 6}) {
  if (subjects == null || subjects.isEmpty) return [];

  final tagged = <String>[];
  final matched = <String>[];
  final seen = <String>{};

  void add(List<String> target, String label) {
    if (label.isEmpty || !seen.add(label.toLowerCase())) return;
    target.add(label);
  }

  for (final raw in subjects) {
    final subject = raw.trim();
    if (subject.isEmpty) continue;

    final lower = subject.toLowerCase();

    if (lower.startsWith('genre:')) {
      add(tagged, _titleCase(subject.substring(6)));
      continue;
    }

    // form:novel, place:england, person:..., time:..., nyt:..., etc.
    if (RegExp(r'^[a-z_]+:').hasMatch(lower)) continue;

    // "British and irish fiction (fictional works by one author)"
    // becomes "british and irish fiction".
    final cleaned = lower.replaceAll(RegExp(r'\s*\(.*?\)'), '').trim();
    if (cleaned.isEmpty) continue;

    final wordCount = cleaned.split(RegExp(r'\s+')).length;

    final looksLikeGenre =
        _genreNames.contains(cleaned) ||
        (wordCount <= 4 && _genreSuffixes.any((s) => cleaned.endsWith(s)));

    if (looksLikeGenre) add(matched, _titleCase(cleaned));
  }

  return [...tagged, ...matched].take(max).toList();
}

// Add or remove entries here to tune what counts as a genre.
const Set<String> _genreNames = {
  'fiction',
  'nonfiction',
  'non-fiction',
  'fantasy',
  'science fiction',
  'romance',
  'mystery',
  'thriller',
  'horror',
  'historical fiction',
  'classic literature',
  'classics',
  'poetry',
  'drama',
  'biography',
  'autobiography',
  'memoir',
  'adventure',
  'humor',
  'humour',
  'satire',
  'philosophy',
  'history',
  'self-help',
  'young adult',
  'gothic',
  'tragedy',
  'comedy',
  'dystopian',
  'crime',
  'short stories',
  'essays',
  'religion',
  'psychology',
  'politics',
  'science',
  'travel',
  'western',
  'folklore',
  'fairy tales',
  'mythology',
};

const List<String> _genreSuffixes = [
  ' fiction',
  ' literature',
  ' stories',
  ' novels',
  ' poetry',
  ' romance',
  ' drama',
];

String _titleCase(String value) {
  const small = {'and', 'or', 'of', 'the', 'in', 'a', 'an', 'for'};

  final words = value.trim().split(RegExp(r'\s+'));

  return [
    for (var i = 0; i < words.length; i++)
      if (words[i].isEmpty)
        ''
      else if (i > 0 && small.contains(words[i].toLowerCase()))
        words[i].toLowerCase()
      else
        words[i][0].toUpperCase() + words[i].substring(1).toLowerCase(),
  ].join(' ');
}
