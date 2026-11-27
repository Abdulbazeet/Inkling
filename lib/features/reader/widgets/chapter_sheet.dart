import 'package:flutter/material.dart';
import 'package:flutter_epub_viewer/flutter_epub_viewer.dart';

class ChapterSheet extends StatefulWidget {
  final List<(EpubChapter, int)> flat;
  final EpubController epubController;
  DateTime? lastHeartbeat;

  ChapterSheet({
    super.key,
    required this.flat,
    required this.epubController,
    required this.lastHeartbeat,
  });

  @override
  State<ChapterSheet> createState() => _ChapterSheetState();
}

class _ChapterSheetState extends State<ChapterSheet> {
  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: .min,
      children: [
        ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.7,
          ),
          child: widget.flat.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(24),
                    child: Text('No chapters available'),
                  ),
                )
              : ListView.builder(
                  itemCount: widget.flat.length,
                  itemBuilder: (context, index) {
                    final (chapter, depth) = widget.flat[index];

                    return ListTile(
                      contentPadding: EdgeInsets.only(
                        left: 16.0 + depth * 16,
                        right: 16,
                      ),
                      title: Text(
                        chapter.title.trim(),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      onTap: () {
                        widget.lastHeartbeat = null;
                        Navigator.of(context).pop();
                        widget.epubController.display(cfi: chapter.href);
                      },
                    );
                  },
                ),
        ),
      ],
    );
  }
}
