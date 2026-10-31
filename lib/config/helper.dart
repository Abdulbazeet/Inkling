import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:inkling/config/service/cache_keys.dart';
import 'package:inkling/config/service/cache_repository.dart';
import 'package:inkling/models/user_library.dart';
import 'package:path_provider/path_provider.dart';

class Helper {
  static CollectionReference<Map<String, dynamic>> get collection =>
      FirebaseFirestore.instance.collection('user_library');

  static CacheRepository _cacheRepository = CacheRepository();
  static Future<Library?> _readCache() async {
    final cached = await _cacheRepository.get(CacheKeys.library);

    if (cached == null) return null;

    try {
      return Library.fromJson(cached);
    } catch (_) {
      return null;
    }
  }

  static Future<Library> loadLibrary(String? uid) async {
    final cached = await _readCache();

    if (cached == null) return Library(userId: uid);

    if (cached.userId == null || cached.userId == uid) return cached;

    await wipeLocal();
    return Library(userId: uid);
  }

  static Future<void> wipeLocal() async {
    final directory = await booksDirectory();

    if (await directory.exists()) {
      await directory.delete(recursive: true);
    }

    await _cacheRepository.remove(CacheKeys.library);
  }

  static Future<Directory> booksDirectory() async {
    final root = await getApplicationDocumentsDirectory();
    return Directory('${root.path}/inkling_books');
  }

  static UserLibrary pickNewer(UserLibrary local, UserLibrary? remote) {
    if (remote == null) return local;

    final localTime = local.lastReadAt;
    final remoteTime = remote.lastReadAt;

    if (localTime != null &&
        (remoteTime == null || localTime.isAfter(remoteTime))) {
      return local;
    }

    return remote;
  }

  static Future<UserLibrary?> findInCache(String workId, String? uid) async {
    final cached = await _readCache();

    if (cached == null || (cached.userId != null && cached.userId != uid)) {
      return null;
    }

    for (final entry in cached.books) {
      if (entry.book.openLibraryWorkId == workId) return entry;
    }

    return null;
  }

  static Future<bool> findInFirestore(String uid, String workId) async {
    try {
      final snapshot = await collection
          .where('userId', isEqualTo: uid)
          .where('book.openLibraryWorkId', isEqualTo: workId)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } on FirebaseException {
      return false;
    }
  }

  static bool titlesMatch(String requested, String result) {
    final requestedKeys = {titleKey(requested), titleKey(mainTitle(requested))}
      ..remove('');

    final resultKeys = {titleKey(result), titleKey(mainTitle(result))}
      ..remove('');

    return requestedKeys.any(resultKeys.contains);
  }

  static String mainTitle(String title) {
    return title.split(RegExp(r'[:;]|\s+or[,\s]|\s+\(')).first;
  }

  static String titleKey(String title) {
    return normalizeBookText(title).replaceFirst(RegExp(r'^(the|a|an)\s+'), '');
  }

  static String surname(String name) {
    final surnamePart = name.contains(',') ? name.split(',').first : name;

    final words = normalizeBookText(surnamePart)
        .split(' ')
        .where((word) => word.isNotEmpty)
        .toList();

    const suffixes = {'jr', 'sr', 'ii', 'iii'};

    while (words.length > 1 && suffixes.contains(words.last)) {
      words.removeLast();
    }

    return words.isEmpty ? '' : words.last;
  }

  static bool sameSurname(String a, String b) {
    if (a == b) return true;

    final shortest = a.length < b.length ? a.length : b.length;
    if (shortest <= 4) return false;

    final longest = a.length > b.length ? a.length : b.length;

    return editDistance(a, b) <= (longest * 0.25).floor();
  }

  static int editDistance(String a, String b) {
    if (a == b) return 0;
    if (a.isEmpty) return b.length;
    if (b.isEmpty) return a.length;

    var previous = List<int>.generate(b.length + 1, (i) => i);

    for (var i = 1; i <= a.length; i++) {
      final current = List<int>.filled(b.length + 1, 0);
      current[0] = i;

      for (var j = 1; j <= b.length; j++) {
        final cost = a[i - 1] == b[j - 1] ? 0 : 1;

        var best = current[j - 1] + 1;
        if (previous[j] + 1 < best) best = previous[j] + 1;
        if (previous[j - 1] + cost < best) best = previous[j - 1] + cost;

        current[j] = best;
      }

      previous = current;
    }

    return previous[b.length];
  }

  static String normalizeBookText(String value) {
    return value
        .toLowerCase()
        .replaceAll(RegExp("['’‘`]"), '')
        .replaceAll(RegExp('[áàâäãå]'), 'a')
        .replaceAll(RegExp('[éèêë]'), 'e')
        .replaceAll(RegExp('[íìîï]'), 'i')
        .replaceAll(RegExp('[óòôöõ]'), 'o')
        .replaceAll(RegExp('[úùûü]'), 'u')
        .replaceAll('ñ', 'n')
        .replaceAll('ç', 'c')
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }
}
