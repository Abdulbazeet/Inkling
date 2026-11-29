import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/service/ai_service.dart';
import 'package:inkling/config/service/user_preference_notifier.dart';
import 'package:inkling/features/reader/widgets/typing_dots.dart';

enum AskScope { chapter, book }

class AskAiWidget extends ConsumerStatefulWidget {
  final String part;
  final String title;
  final String author;
  final String? selectedText;
  final Future<String> Function(AskScope scope, bool spoilerSafe) loadExcerpt;
  const AskAiWidget({
    super.key,
    required this.part,
    required this.title,
    required this.author,
    this.selectedText,
    required this.loadExcerpt,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _AskAiWidgetState();
}

class _AskAiWidgetState extends ConsumerState<AskAiWidget> {
  bool loading = false;
  final controller = TextEditingController();
  final chat = <({bool user, String text, String? note})>[];
  final chips = <({String label, String prompt, AskScope scope})>[
    (
      label: 'Summarize chapter',
      prompt: 'Summarize this chapter.',
      scope: AskScope.chapter,
    ),
    (
      label: 'Summarize the book',
      prompt: 'Summarize the book.',
      scope: AskScope.book,
    ),
    (
      label: 'Explain the main character',
      prompt: 'Explain the main character.',
      scope: AskScope.book,
    ),
    (
      label: 'What is the main theme of this book?',
      prompt: 'What is the main theme of this book?',
      scope: AskScope.book,
    ),
  ];
  final selectionChips = <({String label, String prompt, AskScope scope})>[
    (
      label: 'Explain',
      prompt: 'Explain this passage in context.',
      scope: AskScope.book,
    ),
    (
      label: 'Define',
      prompt: 'What do the key words or names in this passage mean?',
      scope: AskScope.book,
    ),
    (
      label: 'Recap',
      prompt: 'Recap what led up to this passage.',
      scope: AskScope.book,
    ),
  ];

  late bool spoilerSafe;

  @override
  void dispose() {
    controller.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    // Defaults to on while preferences are still loading.
    spoilerSafe =
        ref.read(userPreferenceProvider).value?.isSpoilerGuard ?? true;
  }

  Future<void> _ask(String question, {AskScope scope = AskScope.book}) async {
    final q = question.trim();
    if (q.isEmpty || loading) return;
    final history = [for (final m in chat) (user: m.user, text: m.text)];
    controller.clear();
    setState(() {
      chat.add((user: true, text: q, note: null));
      loading = true;
    });
    _toBottom();
    final hasSelection = (widget.selectedText ?? '').trim().isNotEmpty;
    String? note;
    if (spoilerSafe && !hasSelection) {
      note = scope == AskScope.chapter
          ? 'Spoiler-safe is on, so this only covers the chapter up to where you are reading. Turn it off to include the rest.'
          : 'Spoiler-safe is on, so this stops at where you are reading (${widget.part}). Turn it off to include the rest.';
    }

    String reply;
    String stage = 'excerpt';
    try {
      final excerpt = await widget.loadExcerpt(scope, spoilerSafe);
      debugPrint('ASK AI: excerpt is ${excerpt.length} chars');
      stage = 'model';
      reply = await ref
          .read(aiServiceProvider)
          .ask(
            title: widget.title,
            author: widget.author,
            question: q,
            excerpt: excerpt,
            spoilerSafe: spoilerSafe,
            part: widget.part,
            history: history.length > 6
                ? history.sublist(history.length - 6)
                : history,
          );
    } catch (e, st) {
      debugPrint('ASK AI ERROR at $stage: $e');
      debugPrintStack(stackTrace: st);
      note = null;
      reply = (kDebugMode || const bool.fromEnvironment('APPCHECK_DEBUG'))
          ? 'Error at $stage: $e'
          : 'Something went wrong. Check your connection and try again.';
    }
    if (!mounted) return;
    setState(() {
      chat.add((user: false, text: reply, note: note));
      loading = false;
    });
  }

  final scroll = ScrollController();

  void _toBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scroll.hasClients) return;
      scroll.animateTo(
        scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  Widget _chip(({String label, String prompt, AskScope scope}) chip) {
    return GestureDetector(
      onTap: () => _ask(chip.prompt, scope: chip.scope),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
        decoration: BoxDecoration(
          color: context.colors.aiSoft,
          borderRadius: BorderRadius.circular(25),
        ),
        child: Text(
          chip.label,
          style: context.text.bodyMedium?.copyWith(color: context.colors.ai),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.sizeOf(context).height;
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    final room = screenH - keyboard - 80;
    final sheetH = screenH * 0.75 < room ? screenH * 0.75 : room;
    final selected = widget.selectedText;
    final shownChips = (selected == null || selected.trim().isEmpty)
        ? chips
        : selectionChips;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: sheetH),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: .min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Flexible(
                    child: Text(
                      'Ask about this book',
                      style: context.text.displayMedium?.copyWith(
                        color: context.colors.ai,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(25),
                    onTap: () {
                      setState(() => spoilerSafe = !spoilerSafe);
                      ref
                          .read(userPreferenceProvider.notifier)
                          .updatePreference(spoilerGuard: spoilerSafe);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: spoilerSafe
                            ? context.colors.ai
                            : context.colors.aiSoft,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: Text(
                        spoilerSafe ? 'Spoiler-safe' : 'Spoilers on',
                        style: context.text.bodyMedium?.copyWith(
                          color: spoilerSafe ? Colors.white : context.colors.ai,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Text('Reading up to ${widget.part}'),
              if (selected != null && selected.trim().isNotEmpty) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: context.colors.aiSoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '"$selected"',
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontStyle: FontStyle.italic),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (chat.isEmpty)
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [for (final c in shownChips) _chip(c)],
                )
              else
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final c in shownChips)
                        Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: _chip(c),
                        ),
                    ],
                  ),
                ),
              if (chat.isNotEmpty) const SizedBox(height: 20),
              Flexible(
                child: ListView(
                  controller: scroll,
                  shrinkWrap: true,
                  children: [
                    for (final m in chat)
                      Align(
                        alignment: m.user
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(12),
                          constraints: BoxConstraints(
                            maxWidth: MediaQuery.sizeOf(context).width * 0.8,
                          ),
                          decoration: BoxDecoration(
                            color: m.user
                                ? context.colors.ai
                                : context.colors.aiSoft,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: m.user
                              ? Text(
                                  m.text,
                                  style: const TextStyle(color: Colors.white),
                                )
                              : Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    MarkdownBody(
                                      data: m.text,
                                      styleSheet: MarkdownStyleSheet(
                                        p: AppType.subhead(
                                          context.colors.textPrimary,
                                        ),
                                        listBullet: AppType.subhead(
                                          context.colors.textPrimary,
                                        ),
                                        strong: AppType.subhead(
                                          context.colors.textPrimary,
                                        ).copyWith(fontWeight: FontWeight.w700),
                                        em: AppType.subhead(
                                          context.colors.textPrimary,
                                        ).copyWith(fontStyle: FontStyle.italic),
                                      ),
                                    ),
                                    if (m.note != null) ...[
                                      const SizedBox(height: 8),
                                      Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Icon(
                                            Icons.visibility_off_outlined,
                                            size: 14,
                                            color: context.colors.textSecondary,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              m.note!,
                                              style:
                                                  AppType.footnote(
                                                    context
                                                        .colors
                                                        .textSecondary,
                                                  ).copyWith(
                                                    fontStyle: FontStyle.italic,
                                                  ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ],
                                ),
                        ),
                      ),
                    if (loading)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: context.colors.aiSoft,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: TypingDots(color: context.colors.ai),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      textInputAction: TextInputAction.send,
                      onSubmitted: _ask,
                      decoration: InputDecoration(
                        hintText: 'Ask a question',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                    ),
                  ),
                  IconButton(
                    onPressed: () => _ask(controller.text),
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
