import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/service/library_notifier.dart';

class ContinueReadingWidget extends ConsumerStatefulWidget {
  const ContinueReadingWidget({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() =>
      _ContinueReadingWidgetState();
}

class _ContinueReadingWidgetState extends ConsumerState<ContinueReadingWidget> {
  @override
  Widget build(BuildContext context) {
    final books = ref.watch(libraryProvider).value ?? [];

    final reading = [
      for (final entry in books)
        if (entry.lastReadAt != null && !entry.isFinished) entry,
    ]..sort((a, b) => b.lastReadAt!.compareTo(a.lastReadAt!));

    if (reading.isEmpty) {
      return const Column(
        children: [SizedBox(height: 30), Text("No reading history yet")],
      );
    }

    final entry = reading.first;
    final book = entry.book;
    final percent = (entry.progress * 100).round();
    final ago = DateTime.now().difference(entry.lastReadAt!);
    final agoText = ago.inMinutes < 1
        ? 'Just now'
        : ago.inHours < 1
        ? '${ago.inMinutes}m ago'
        : ago.inDays < 1
        ? '${ago.inHours}h ago'
        : '${ago.inDays}d ago';

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => context.push('/reader', extra: entry),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: SizedBox(
                height: 110,
                width: 75,
                child: book.coverUrl != null && book.coverUrl!.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: book.coverUrl!,
                        fit: BoxFit.cover,
                        placeholder: (context, url) =>
                            Container(color: Colors.grey.shade300),
                        errorWidget: (context, url, error) => Container(
                          color: Colors.grey.shade300,
                          alignment: Alignment.center,
                          child: const Icon(Icons.menu_book_rounded),
                        ),
                      )
                    : Container(
                        color: Colors.grey.shade300,
                        alignment: Alignment.center,
                        child: const Icon(Icons.menu_book_rounded),
                      ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    book.title?.trim().isNotEmpty == true
                        ? book.title!
                        : 'Untitled',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    book.authors?.isNotEmpty == true
                        ? book.authors!.join(', ')
                        : 'Unknown author',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: context.text.bodySmall?.copyWith(
                      color: context.colors.textPrimary.withValues(alpha: .6),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: entry.progress,
                      minHeight: 6,
                      color: context.colors.accent,
                      backgroundColor: context.colors.accentSoft,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '$percent% read · $agoText',
                        style: context.text.bodySmall?.copyWith(
                          color: context.colors.textPrimary.withValues(
                            alpha: .6,
                          ),
                        ),
                      ),
                      Row(
                        children: [
                          Text(
                            'Continue',
                            style: context.text.bodySmall?.copyWith(
                              color: context.colors.accent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Icon(
                            Icons.chevron_right_rounded,
                            size: 18,
                            color: context.colors.accent,
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
