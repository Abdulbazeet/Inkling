import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:csv/csv.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:inkling/config/helper.dart';
import 'package:path_provider/path_provider.dart';

class GutenbergCatalog {
  static const String _catalogUrl =
      'https://www.gutenberg.org/cache/epub/feeds/pg_catalog.csv';
  static const Duration _maxAge = Duration(days: 7);

  static Future<List<Map<String, dynamic>>>? _index;

  static String _buildIndex(String path) {
    final rows = const CsvToListConverter(shouldParseNumbers: false)
        .convert(File(path).readAsStringSync());

    final entries = <Map<String, dynamic>>[];

    for (final row in rows.skip(1)) {
      if (row.length < 6 || row[1].toString() != 'Text') continue;

      final id = row[0].toString().trim();
      final title = row[3].toString().replaceAll(RegExp(r'\s+'), ' ').trim();

      if (title.isEmpty || int.tryParse(id) == null) continue;

      entries.add({
        'id': id,
        'k': [Helper.titleKey(title), Helper.titleKey(Helper.mainTitle(title))],
        's': row[5]
            .toString()
            .split(';')
            .map(Helper.surname)
            .where((surname) => surname.isNotEmpty)
            .toList(),
        'l': row[4].toString(),
      });
    }
    if (entries.length < 1000) throw Exception('Catalog looks invalid');

    return jsonEncode(entries);
  }

  Future<String?> find({
    required String title,
    required List<String> authors,
  }) async {
    _index ??= (() async {
      final root = await getApplicationDocumentsDirectory();
      final file = File('${root.path}/gutenberg_index.json');
      final exists = await file.exists();
      final isFresh =
          exists &&
          DateTime.now().difference(await file.lastModified()) < _maxAge;

      if (!isFresh) {
        final temporary = File('${file.path}.part');

        try {
          await Dio(BaseOptions(connectTimeout: const Duration(seconds: 20)))
              .download(
                _catalogUrl,
                temporary.path,
                options: Options(receiveTimeout: const Duration(minutes: 3)),
              );

          await file.writeAsString(await compute(_buildIndex, temporary.path));
        } catch (_) {
          if (!exists) rethrow;
        } finally {
          if (await temporary.exists()) await temporary.delete();
        }
      }

      final decoded = jsonDecode(await file.readAsString()) as List<dynamic>;
      if (decoded.length < 1000) {
        await file.delete();
        throw Exception('Gutenberg index was empty');
      }

      return decoded
          .map((item) => Map<String, dynamic>.from(item as Map))
          .toList();
    })();

    final List<Map<String, dynamic>> entries;

    try {
      entries = await _index!;
    } catch (_) {
      _index = null;
      rethrow;
    }

    final requestedKeys = {
      Helper.titleKey(title),
      Helper.titleKey(Helper.mainTitle(title)),
    }..remove('');

    final requestedSurnames = authors
        .map(Helper.surname)
        .where((surname) => surname.isNotEmpty)
        .toList();

    String? exactAny;
    String? partialEnglish;
    String? partialAny;

    for (final entry in entries) {
      final keys = (entry['k'] as List<dynamic>).cast<String>();

      final exact = keys.any(requestedKeys.contains);
      final partial =
          !exact &&
          keys.any(
            (key) => requestedKeys.any(
              (requested) =>
                  key.startsWith('$requested ') ||
                  requested.startsWith('$key '),
            ),
          );

      if (!exact && !partial) continue;

      final candidateSurnames = (entry['s'] as List<dynamic>).cast<String>();

      final bothHaveAuthors =
          requestedSurnames.isNotEmpty && candidateSurnames.isNotEmpty;

      final authorMatches = bothHaveAuthors
          ? requestedSurnames.any(
              (requested) => candidateSurnames.any(
                (candidate) => Helper.sameSurname(requested, candidate),
              ),
            )
          : exact;

      if (!authorMatches) continue;

      final url =
          'https://www.gutenberg.org/cache/epub/${entry['id']}/pg${entry['id']}-images.epub';

      final isEnglish = (entry['l'] as String)
          .split(';')
          .map((language) => language.trim())
          .contains('en');

      if (exact && isEnglish) return url;

      if (exact) {
        exactAny ??= url;
      } else if (isEnglish) {
        partialEnglish ??= url;
      } else {
        partialAny ??= url;
      }
    }

    return exactAny ?? partialEnglish ?? partialAny;
  }
}
