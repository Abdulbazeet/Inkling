import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_epub_viewer/flutter_epub_viewer.dart';
import 'package:flutter_foreground_task/flutter_foreground_task.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/service/books_notifier.dart';
import 'package:inkling/config/service/cache_keys.dart';
import 'package:inkling/config/service/cache_repository.dart';
import 'package:inkling/config/service/download_notifier.dart';
import 'package:inkling/config/service/epub_text.dart';
import 'package:inkling/config/service/library_notifier.dart';
import 'package:inkling/features/reader/services/reading_repository.dart';
import 'package:inkling/features/reader/widgets/ask_ai_widget.dart';
import 'package:inkling/features/reader/widgets/chapter_sheet.dart';
import 'package:inkling/models/user_library.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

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
  double _fontSize = 19;
  late UserLibrary _entry;
  late final ReadingRepository _reading;
  DateTime? _lastHeartbeat;
  int _cacheSeconds = 0;
  int _cloudSeconds = 0;

  final EpubController _epubController = EpubController();

  late final EpubDisplaySettings _displaySettings = EpubDisplaySettings(
    flow: EpubFlow.paginated,
    snap: true,
    theme: EpubTheme.custom(
      backgroundDecoration: BoxDecoration(color: Colors.white),

      foregroundColor: Colors.black,
      customCss: {
        'p, span, div, li, a, em, strong, i, b, td, blockquote': {
          'font-size': '1em !important',
        },
        'h1': {'font-size': '1.8em !important'},
        'h2': {'font-size': '1.5em !important'},
        'h3': {'font-size': '1.3em !important'},
        'h4, h5, h6': {'font-size': '1.1em !important'},
      },
    ),
    fontSize: _fontSize.toInt(),
  );

  late final EpubContextMenu _contextMenu = EpubContextMenu(
    items: [
      EpubContextMenuItem(
        id: 1,
        title: 'Highlight',
        action: () {
          final selection = _selection;
          if (selection == null) return;
          _epubController.addHighlight(cfi: selection.selectionCfi);
        },
      ),
      EpubContextMenuItem(
        id: 2,
        title: 'Ask AI',
        action: () => _openSheet(_selection?.selectedText),
      ),
    ],
  );

  EpubSource? _source;
  String? _initialCfi;
  String? _error;
  EpubTextSelection? _selection;
  List<EpubChapter> _chapters = [];

  Timer? _saveTimer;
  EpubLocation? _lastLocation;
  Offset? _touchStart;
  DateTime? _touchStartedAt;
  bool _unsaved = false;
  bool _unsynced = false;
  bool _scrubbing = false;
  bool _showControls = true;
  final FlutterTts _tts = FlutterTts();
  EpubText? _epubText;
  List<String> _queue = [];
  int _spine = 0;
  int _sentence = 0;
  int _syncToken = 0;
  bool _speaking = false;
  bool _inBackground = false;
  double? _bgProgress;
  String? _bgCfi;
  DateTime _lastBgSave = DateTime.now();
  String? _spokenCfi;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);
    WakelockPlus.enable();

    _notifier = ref.read(bookNotifierProvider.notifier);
    _library = ref.read(libraryProvider.notifier);
    _entry = widget.entry;
    _progress = ValueNotifier(_entry.progress);
    _reading = ref.read(readingRepositoryProvider);

    _prepare();
    _tts.awaitSpeakCompletion(true);
    _tts.setLanguage('en-US');
    _tts.setSpeechRate(0.5);
    if (Platform.isIOS) {
      _tts.setSharedInstance(true);
      _tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
        IosTextToSpeechAudioCategoryOptions.allowBluetooth,
        IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
        IosTextToSpeechAudioCategoryOptions.mixWithOthers,
      ]);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    WakelockPlus.disable();
    _speaking = false;
    _tts.stop();
    if (Platform.isAndroid) FlutterForegroundTask.stopService();
    _saveTimer?.cancel();
    _accrue();
    unawaited(_save(syncToCloud: true));
    _progress.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      _inBackground = true;
      _accrue();
      if (!_speaking) _lastHeartbeat = null;
      _saveTimer?.cancel();
      unawaited(_save(syncToCloud: true));
    } else if (state == AppLifecycleState.resumed) {
      _inBackground = false;
      if (_speaking && _sentence < _queue.length) {
        _syncViewer(
          _queue[_sentence],
        ); // add: jump the page back to the current line
      }
      WakelockPlus.enable();
      if (_lastLocation != null) _lastHeartbeat = DateTime.now();
    }
  }

  Future<void> _toggleSpeech() async {
    if (_speaking) {
      await _stopSpeech();
      return;
    }

    final file = await _notifier.getLocalFile(_entry.id);
    if (file == null) return;

    _epubText ??= await EpubText.open(file);

    final cfi = _lastLocation?.startCfi ?? _initialCfi;
    _spine = (cfi == null ? null : EpubText.spineIndexOf(cfi)) ?? 0;
    _queue = _epubText!.sentences(_spine);
    _sentence = 0;

    // Start from the top of the page the user is looking at.
    try {
      final page = ((await _epubController.extractCurrentPageText()).text ?? '')
          .trim();
      final probe = page.split(RegExp(r'\s+')).take(6).join(' ');
      final i = _queue.indexWhere((s) => s.contains(probe));
      if (i >= 0) _sentence = i;
    } catch (_) {}

    if (Platform.isAndroid) {
      await FlutterForegroundTask.requestNotificationPermission();
      await FlutterForegroundTask.startService(
        serviceId: 256,
        notificationTitle: _entry.book.title ?? 'Reading aloud',
        notificationText: 'Reading aloud',
      );
    }

    setState(() => _speaking = true);
    _speakLoop();
  }

  Future<void> _speakLoop() async {
    while (_speaking) {
      if (_sentence >= _queue.length) {
        _spine++;
        if (_spine >= _epubText!.length) break; // end of book
        _queue = _epubText!.sentences(_spine);
        _sentence = 0;
        continue;
      }

      final text = _queue[_sentence];
      unawaited(_syncViewer(text)); // don't make speech wait for the highlight
      await _tts.speak(text); // returns when the sentence is finished
      if (!_speaking) return;
      _sentence++;
      _trackBackground();
    }
    if (_speaking) await _stopSpeech();
  }

  Future<void> _syncViewer(String sentence) async {
    if (_inBackground || !_speaking) return;
    final token = ++_syncToken;
    try {
      final query = sentence.length > 60 ? sentence.substring(0, 60) : sentence;
      final results = await _epubController.search(query: query);
      if (results.isEmpty || token != _syncToken || _inBackground) return;

      final cfi = results.first.cfi;
      final previous = _spokenCfi;
      _spokenCfi = cfi;

      if (previous != null) _epubController.removeHighlight(cfi: previous);
      _epubController.addHighlight(
        cfi: cfi,
        color: Colors.yellow,
        opacity: 0.4,
      );
      _epubController.display(
        cfi: cfi,
      ); // turns the page when the line is on the next one
    } catch (_) {}
  }

  Future<void> _stopSpeech() async {
    _speaking = false;
    _syncToken++;
    await _tts.stop();
    if (Platform.isAndroid) await FlutterForegroundTask.stopService();

    final cfi = _spokenCfi;
    if (cfi != null) _epubController.removeHighlight(cfi: cfi);
    _spokenCfi = null;

    if (mounted) setState(() {});
  }

  void _accrue() {
    final now = DateTime.now();
    final last = _lastHeartbeat;
    _lastHeartbeat = now;
    if (last == null) return;

    final seconds = now.difference(last).inSeconds.clamp(0, 120).toInt();
    _cacheSeconds += seconds;
    _cloudSeconds += seconds;
  }

  Future<void> _prepare() async {
    try {
      final savedSize = await ref
          .read(cacheRepositoryProvider)
          .get(CacheKeys.readerFontSize);
      _fontSize = double.tryParse(savedSize ?? '') ?? 19;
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
    final seconds = _cacheSeconds;
    final cloudSeconds = syncToCloud ? _cloudSeconds : 0;
    _cacheSeconds = 0;
    if (syncToCloud) _cloudSeconds = 0;

    if (seconds > 0 || cloudSeconds > 0) {
      try {
        await _reading.addSeconds(
          bookId: _entry.id,
          seconds: seconds,
          cloudSeconds: cloudSeconds,
        );
      } catch (_) {
        _cacheSeconds += seconds;
        if (syncToCloud) _cloudSeconds += cloudSeconds;
      }
    }
    final progress = _bgProgress ?? _lastLocation?.progress;
    final cfi = _bgCfi ?? _lastLocation?.startCfi;
    if (progress == null || cfi == null) return;

    final needed = syncToCloud ? (_unsaved || _unsynced) : _unsaved;
    if (!needed) return;

    _unsaved = false;
    if (syncToCloud) _unsynced = false;

    try {
      await _library.updateProgress(
        id: _entry.id,
        progress: progress,
        locator: {'cfi': cfi},
        syncToCloud: syncToCloud,
      );
    } catch (_) {
      _unsaved = true;
      if (syncToCloud) _unsynced = true;
    }
  }

  void _trackBackground() {
    if (!_inBackground || _epubText == null) return;

    _accrue(); // reading time keeps counting

    final inChapter = _queue.isEmpty ? 0.0 : _sentence / _queue.length;
    _bgProgress = ((_spine + inChapter) / _epubText!.length)
        .clamp(0.0, 1.0)
        .toDouble();
    // Start of the chapter being read: a safe place to reopen if the app dies.
    _bgCfi = 'epubcfi(/6/${(_spine + 1) * 2}!)';
    _unsaved = true;
    _unsynced = true;

    final now = DateTime.now();
    if (now.difference(_lastBgSave) > const Duration(seconds: 30)) {
      _lastBgSave = now;
      unawaited(_save(syncToCloud: true)); // local + cloud, same as pause
    }
  }

  void _openSheet(String? selectedText) {
    if (selectedText == null) _selection = null;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => AskAiWidget(
        part: '${(_progress.value * 100).round()}%',
        title: _entry.book.title ?? 'this book',
        author: _entry.book.authors?.join(', ') ?? 'an unknown author',
        selectedText: selectedText,
        loadExcerpt: _loadExcerpt,
      ),
    );
  }

  static const _maxChars = 300000; // about 75K tokens

  Future<EpubText?> _ensureText() async {
    if (_epubText != null) return _epubText;
    final file = await _notifier.getLocalFile(_entry.id);
    if (file == null) return null;
    return _epubText = await EpubText.open(file);
  }

  int _currentSpine() {
    final cfi = _lastLocation?.startCfi ?? _initialCfi;
    return (cfi == null ? null : EpubText.spineIndexOf(cfi)) ?? 0;
  }

  // How many sentences of this chapter the user has read.
  Future<int> _readCount(List<String> sentences, int spine) async {
    try {
      final page = ((await _epubController.extractCurrentPageText()).text ?? '')
          .trim();
      final probe = page.split(RegExp(r'\s+')).take(6).join(' ');
      var i = sentences.indexWhere((s) => s.contains(probe));
      if (i >= 0) {
        var chars = 0;
        while (i < sentences.length && chars < page.length) {
          chars += sentences[i].length + 1;
          i++;
        }
        return i;
      }
    } catch (_) {}
    // Fallback: estimate from overall progress, so we never over-share.
    final frac = (_progress.value * _epubText!.length - spine).clamp(0.0, 1.0);
    return (sentences.length * frac).ceil();
  }

  Future<String> _loadExcerpt(AskScope scope, bool spoilerSafe) async {
    final text = await _ensureText();
    if (text == null) return '';
    final spine = _currentSpine();

    final selected = _selection?.selectedText;
    if (selected != null && selected.trim().isNotEmpty) {
      final s = text.sentences(
        EpubText.spineIndexOf(_selection!.selectionCfi) ?? spine,
      );
      final probe = selected.trim().split(RegExp(r'\s+')).take(5).join(' ');
      final i = s.indexWhere((x) => x.contains(probe));
      if (i < 0) return 'Selected passage: "$selected"';
      final from = (i - 8).clamp(0, s.length).toInt();
      final to = (spoilerSafe ? i + 1 : i + 9).clamp(0, s.length).toInt();
      return 'Selected passage: "$selected"\n\nSurrounding text:\n${s.sublist(from, to).join(' ')}';
    }

    if (scope == AskScope.chapter) {
      final s = text.sentences(spine);
      final end = spoilerSafe ? await _readCount(s, spine) : s.length;
      return s.take(end).join(' ');
    }

    final last = spoilerSafe ? spine : text.length - 1;
    final buffer = StringBuffer();
    for (var i = 0; i <= last; i++) {
      final s = text.sentences(i);
      final end = (spoilerSafe && i == last)
          ? await _readCount(s, i)
          : s.length;
      buffer.write('${s.take(end).join(' ')}\n\n');
    }
    final out = buffer.toString();
    if (out.length <= _maxChars) return out;
    // Spoiler-safe keeps the most recent text; otherwise keep the start.
    return spoilerSafe
        ? out.substring(out.length - _maxChars)
        : out.substring(0, _maxChars);
  }

  @override
  Widget build(BuildContext context) {
    final source = _source;
    final isReading = _error == null && source != null;
    final Widget body;

    final title = Text(
      _entry.book.title ?? 'Reading',
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
    );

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
      body = Stack(
        children: [
          Positioned.fill(
            child: SafeArea(
              child: EpubViewer(
                epubController: _epubController,
                epubSource: source,
                initialCfi: _initialCfi,
                displaySettings: _displaySettings,
                selectionContextMenu: _contextMenu,
                onChaptersLoaded: (chapters) {
                  setState(() => _chapters = chapters);
                },
                onTextSelected: (selection) => _selection = selection,
                onTouchDown: (x, y) {
                  _touchStart = Offset(x, y);
                  _touchStartedAt = DateTime.now();
                },
                onTouchUp: (x, y) {
                  final start = _touchStart;
                  final startedAt = _touchStartedAt;
                  if (start == null || startedAt == null) return;

                  final isTap =
                      (Offset(x, y) - start).distance < 0.02 &&
                      DateTime.now().difference(startedAt) <
                          const Duration(milliseconds: 300);
                  if (!isTap) return;

                  if (x < 0.3) {
                    _epubController.prev();
                  } else if (x > 0.7) {
                    _epubController.next();
                  } else {
                    setState(() => _showControls = !_showControls);
                  }
                },
                onRelocated: (location) {
                  _bgProgress = null;
                  _bgCfi = null;
                  _accrue();
                  _lastLocation = location;
                  _unsaved = true;
                  _unsynced = true;
                  if (!_scrubbing) _progress.value = location.progress;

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
          ),
          if (_showControls)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: AppBar(
                title: title,
                backgroundColor: context.colors.bg,
                foregroundColor: context.colors.textPrimary,
                actions: [
                  IconButton(
                    icon: Icon(
                      _speaking
                          ? Icons.stop_circle_outlined
                          : Icons.volume_up_rounded,
                    ),
                    onPressed: _toggleSpeech,
                  ),
                  IconButton(
                    icon: const Icon(Icons.text_fields_rounded),
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        builder: (sheetContext) => StatefulBuilder(
                          builder: (context, setSheetState) => Padding(
                            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                            child: Column(
                              mainAxisSize: .min,
                              children: [
                                Row(
                                  children: [
                                    Text('A', style: context.text.bodySmall),
                                    Expanded(
                                      child: Slider(
                                        min: 14,
                                        max: 28,
                                        divisions: 14,
                                        value: _fontSize,
                                        label: _fontSize.round().toString(),
                                        onChanged: (value) => setSheetState(
                                          () => _fontSize = value,
                                        ),
                                        onChangeEnd: (value) {
                                          _epubController.setFontSize(
                                            fontSize: value,
                                          );
                                          ref
                                              .read(cacheRepositoryProvider)
                                              .save(
                                                CacheKeys.readerFontSize,
                                                value.toString(),
                                              );
                                        },
                                      ),
                                    ),
                                    Text(
                                      'A',
                                      style: context.text.headlineSmall,
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  IconButton(
                    icon: const Icon(Icons.list_rounded),
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        builder: (context) {
                          final flat = <(EpubChapter, int)>[];
                          final stack = [
                            for (final chapter in _chapters.reversed)
                              (chapter, 0),
                          ];

                          while (stack.isNotEmpty) {
                            final (chapter, depth) = stack.removeLast();
                            flat.add((chapter, depth));
                            stack.addAll([
                              for (final sub in chapter.subitems.reversed)
                                (sub, depth + 1),
                            ]);
                          }
                          return ChapterSheet(
                            flat: flat,
                            epubController: _epubController,
                            lastHeartbeat: _lastHeartbeat,
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          if (_showControls)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Align(
                    alignment: Alignment.centerRight,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: ElevatedButton.icon(
                        onPressed: () => _openSheet(null),
                        icon: const Icon(Icons.auto_awesome),
                        label: const Text('Ask AI'),
                      ),
                    ),
                  ),
                  Material(
                    color: context.colors.surface,
                    child: SafeArea(
                      top: false,
                      child: ValueListenableBuilder<double>(
                        valueListenable: _progress,
                        builder: (context, value, _) {
                          return Row(
                            children: [
                              Expanded(
                                child: Slider(
                                  value: value.clamp(0.0, 1.0).toDouble(),
                                  onChangeStart: (_) => _scrubbing = true,
                                  onChanged: (newValue) {
                                    _progress.value = newValue;
                                  },
                                  onChangeEnd: (newValue) {
                                    _lastHeartbeat = null;
                                    _scrubbing = false;
                                    _epubController.toProgressPercentage(
                                      newValue,
                                    );
                                  },
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.only(right: 16),
                                child: Text('${(value * 100).round()}%'),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      );
    }

    return Scaffold(
      appBar: isReading
          ? null
          : AppBar(title: title, backgroundColor: context.colors.bg),
      body: body,
    );
  }
}
