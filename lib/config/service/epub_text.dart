import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:archive/archive_io.dart';
import 'package:xml/xml.dart';

class EpubText {
  EpubText._(this._archive, this._opfPath, this._hrefs);

  final Archive _archive;
  final String _opfPath;
  final List<String> _hrefs; // spine order

  int get length => _hrefs.length;

  /// "epubcfi(/6/8!/4/2...)" -> spine index 3
  static int? spineIndexOf(String cfi) {
    final m = RegExp(r'epubcfi\(/6/(\d+)').firstMatch(cfi);
    if (m == null) return null;
    return int.parse(m.group(1)!) ~/ 2 - 1;
  }

  static Future<EpubText> open(File epub) async {
    final archive = ZipDecoder().decodeBytes(await epub.readAsBytes());

    final container = XmlDocument.parse(
      utf8.decode(
        archive.findFile('META-INF/container.xml')!.content as List<int>,
      ),
    );
    final opfPath = container
        .findAllElements('rootfile')
        .first
        .getAttribute('full-path')!;
    final opf = XmlDocument.parse(
      utf8.decode(archive.findFile(opfPath)!.content as List<int>),
    );

    final manifest = {
      for (final i in opf.findAllElements('item'))
        i.getAttribute('id')!: i.getAttribute('href')!,
    };
    final hrefs = [
      for (final r in opf.findAllElements('itemref'))
        if (manifest[r.getAttribute('idref')] != null)
          manifest[r.getAttribute('idref')]!,
    ];

    return EpubText._(archive, opfPath, hrefs);
  }

  List<String> sentences(int spineIndex) {
    if (spineIndex < 0 || spineIndex >= _hrefs.length) return [];
    try {
      final path = Uri.parse(_opfPath)
          .resolve(Uri.decodeFull(_hrefs[spineIndex]))
          .path;
      final file = _archive.findFile(path);
      if (file == null) return [];

      final doc = XmlDocument.parse(
        utf8.decode(file.content as List<int>, allowMalformed: true),
      );
      final body = doc.findAllElements('body').firstOrNull ?? doc.rootElement;
      final text = body.innerText.replaceAll(RegExp(r'\s+'), ' ').trim();
      if (text.isEmpty) return [];

      // Android's speech engine rejects very long input, so cap each piece.
      return text
          .split(RegExp(r'(?<=[.!?…])\s+'))
          .where((s) => s.trim().isNotEmpty)
          .expand(
            (s) => s.length <= 3000
                ? [s]
                : [
                    for (var i = 0; i < s.length; i += 3000)
                      s.substring(i, min(i + 3000, s.length)),
                  ],
          )
          .toList();
    } catch (_) {
      return [];
    }
  }
}
