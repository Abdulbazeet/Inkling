import 'dart:async';

import 'package:book/config/service/books_notifier.dart';
import 'package:book/config/service/download_notifier.dart';
import 'package:book/models/user_library.dart';
import 'package:flutter/material.dart';
import 'package:flutter_epub_viewer/flutter_epub_viewer.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Opens one library book.
///
/// - Uses the EPUB on this device, or downloads it again if it is missing
///   (new device, or after sign-out).
/// - Resumes from the saved position (locator['cfi']).
/// - Saves progress to the cache while reading, and to the cloud when the
///   reader closes or the app goes to the background.
class ReaderScreen extends ConsumerStatefulWidget {
  const ReaderScreen({super.key, required this.entry});

  /// The library record of the book to open (from the library screen).
  final UserLibrary entry;

  @override
  ConsumerState<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends ConsumerState<ReaderScreen>
    with WidgetsBindingObserver {
  // Captured once so it can still be used while the screen is closing.
  late final BooksNotifier _notifier;

  final EpubController _epubController = EpubController();

  // Created once. Rebuilding the viewer with a new settings object or a new
  // source would reload the book.
  final EpubDisplaySettings _displaySettings = EpubDisplaySettings(
    flow: EpubFlow.paginated,
    snap: true,
  );

  // Drives the progress bar without rebuilding the viewer.
  late final ValueNotifier<double> _progress;

  // May be replaced by a newer record after a re-download.
  late UserLibrary _entry;

  EpubSource? _source;
  String? _initialCfi;
  String? _error;

  Timer? _saveTimer;
  EpubLocation? _lastLocation;
  bool _unsaved = false; // newer than the cache
  bool _unsynced = false; // newer than the cloud

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _notifier = ref.read(bookNotifierProvider.notifier);
    _entry = widget.entry;
    _progress = ValueNotifier(_entry.progress);

    _prepare();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _saveTimer?.cancel();

    // Final save to the cache and the cloud. Not awaited: the notifier
    // outlives this screen.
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

  /// Finds the file (downloading it again if needed) and builds the source.
  Future<void> _prepare() async {
    try {
      var file = await _notifier.getLocalFile(_entry.id);

      if (file == null) {
        final record = await _notifier.downloadBook(
          book: _entry.book,
          downloadUrl: _entry.downloadUrl,
        );

        // The record may carry newer progress from the cloud.
        _entry = record;
        _progress.value = record.progress;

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

  void _retry() {
    setState(() => _error = null);
    _prepare();
  }

  void _onRelocated(EpubLocation location) {
    _lastLocation = location;
    _unsaved = true;
    _unsynced = true;
    _progress.value = location.progress;

    // Save to the cache two seconds after the reader stops moving, so the
    // cache is not rewritten on every page turn.
    _saveTimer?.cancel();
    _saveTimer = Timer(
      const Duration(seconds: 2),
      () => _save(syncToCloud: false),
    );
  }

  Future<void> _save({required bool syncToCloud}) async {
    final location = _lastLocation;
    if (location == null) return;

    final needed = syncToCloud ? (_unsaved || _unsynced) : _unsaved;
    if (!needed) return;

    _unsaved = false;
    if (syncToCloud) _unsynced = false;

    try {
      await _notifier.updateProgress(
        id: _entry.id,
        progress: location.progress,
        locator: {'cfi': location.startCfi},
        syncToCloud: syncToCloud,
      );
    } catch (_) {
      // Saving progress must never break reading. Try again next time.
      _unsaved = true;
      if (syncToCloud) _unsynced = true;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Controls stay outside the viewer's area: the package warns that
      // widgets drawn over the viewer may not receive taps.
      appBar: AppBar(
        title: Text(
          _entry.book.title ?? 'Reading',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 16),
              FilledButton(onPressed: _retry, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }

    final source = _source;

    // Still preparing: either checking the file or downloading it again.
    if (source == null) {
      final progressMap = ref.watch(downloadProgressProvider);
      final isDownloading = progressMap.containsKey(_entry.downloadUrl);
      final value = progressMap[_entry.downloadUrl];

      final label = !isDownloading
          ? 'Opening book...'
          : value == null
          ? 'Downloading...'
          : 'Downloading ${(value * 100).round()}%';

      return Center(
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
    }

    return Column(
      children: [
        Expanded(
          child: EpubViewer(
            epubController: _epubController,
            epubSource: source,
            initialCfi: _initialCfi,
            displaySettings: _displaySettings,
            onRelocated: _onRelocated,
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
}
