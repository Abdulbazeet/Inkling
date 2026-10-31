import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_epub_viewer/flutter_epub_viewer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inkling/config/service/books_notifier.dart';
import 'package:inkling/config/service/download_notifier.dart';
import 'package:inkling/config/service/library_notifier.dart';
import 'package:inkling/models/user_library.dart';

class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({super.key, required this.entry});

  final UserLibrary entry;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen>
    with WidgetsBindingObserver {
  late final BooksNotifier _notifier;
  late final LibraryNotifier _library;
  late final ValueNotifier<double> _progress;
  late UserLibrary _entry;

  final EpubController _epubController = EpubController();

  final EpubDisplaySettings _displaySettings = EpubDisplaySettings(
    flow: EpubFlow.paginated,
    snap: true,
  );

  EpubSource? _source;
  String? _initialCfi;
  String? _error;

  Timer? _saveTimer;
  EpubLocation? _lastLocation;
  bool _unsaved = false;
  bool _unsynced = false;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _notifier = ref.read(bookNotifierProvider.notifier);
    _library = ref.read(libraryProvider.notifier);
    _entry = widget.entry;
    _progress = ValueNotifier(_entry.progress);

    _prepare();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveTimer?.cancel();
    unawaited(_save(syncToCloud: true));
    _progress.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _saveTimer?.cancel();
      unawaited(_save(syncToCloud: true));
    }
  }

  Future<void> _prepare() async {
    try {
      var file = await _notifier.getLocalFile(_entry.id);

      if (file == null) {
        final record = await _notifier.downloadBook(
          book: _entry.book,
          downloadUrl: _entry.downloadUrl,
        );

        _entry = record;
        _progress.value = record.progress;
        _library.upsert(record);

        file = await _notifier.getLocalFile(_entry.id);
      }

      if (file == null) throw Exception('The book file is missing.');

      final readyFile = file;

      if (!mounted) return;

      setState(() {
        _initialCfi = _entry.locator?['cfi'] as String?;
        _source = EpubSource.fromFile(readyFile);
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _error =
            'Could not open this book. Check your connection and try again.';
      });
    }
  }

  Future<void> _save({required bool syncToCloud}) async {
    final location = _lastLocation;
    if (location == null) return;

    final needed = syncToCloud ? (_unsaved || _unsynced) : _unsaved;
    if (!needed) return;

    _unsaved = false;
    if (syncToCloud) _unsynced = false;

    try {
      await _library.updateProgress(
        id: _entry.id,
        progress: location.progress,
        locator: {'cfi': location.startCfi},
        syncToCloud: syncToCloud,
      );
    } catch (_) {
      _unsaved = true;
      if (syncToCloud) _unsynced = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    final source = _source;
    final Widget body;

    if (_error != null) {
      body = Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  setState(() => _error = null);
                  _prepare();
                },
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    } else if (source == null) {
      final progressMap = ref.watch(downloadProgressProvider);
      final isDownloading = progressMap.containsKey(_entry.downloadUrl);
      final value = progressMap[_entry.downloadUrl];

      final label = !isDownloading
          ? 'Opening book...'
          : value == null
          ? 'Downloading...'
          : 'Downloading ${(value * 100).round()}%';

      body = Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LinearProgressIndicator(value: isDownloading ? value : null),
              const SizedBox(height: 12),
              Text(label),
            ],
          ),
        ),
      );
    } else {
      body = Column(
        children: [
          Expanded(
            child: EpubViewer(
              epubController: _epubController,
              epubSource: source,
              initialCfi: _initialCfi,
              displaySettings: _displaySettings,
              onRelocated: (location) {
                _lastLocation = location;
                _unsaved = true;
                _unsynced = true;
                _progress.value = location.progress;

                _saveTimer?.cancel();
                _saveTimer = Timer(
                  const Duration(seconds: 2),
                  () => _save(syncToCloud: false),
                );
              },
              onLoadError: (_) {
                if (!mounted) return;

                setState(() {
                  _source = null;
                  _error = 'This book could not be opened.';
                });
              },
            ),
          ),
          ValueListenableBuilder<double>(
            valueListenable: _progress,
            builder: (context, value, _) {
              return SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                  child: Row(
                    children: [
                      Expanded(child: LinearProgressIndicator(value: value)),
                      const SizedBox(width: 12),
                      Text('${(value * 100).round()}%'),
                    ],
                  ),
                ),
              );
            },
          ),
        ],
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _entry.book.title ?? 'Reading',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: body,
    );
  }
}
