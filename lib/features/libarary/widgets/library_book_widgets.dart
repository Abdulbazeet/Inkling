import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:inkling/common/app_theme.dart';
import 'package:inkling/models/user_library.dart';

class LibraryBookWidgets extends StatefulWidget {
  final UserLibrary? userLibrary;
  const LibraryBookWidgets({super.key, this.userLibrary});

  @override
  State<LibraryBookWidgets> createState() => _LibraryBookWidgetsState();
}

class _LibraryBookWidgetsState extends State<LibraryBookWidgets> {
  @override
  Widget build(BuildContext context) {
    return widget.userLibrary != null
        ? InkWell(
            onTap: () {
              // Handle tap on the book
              context.push('/reader', extra: widget.userLibrary);
            },
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      ClipRRect(
                        child: widget.userLibrary!.book.coverUrl != null
                            ? Image.network(
                                widget.userLibrary!.book.coverUrl!,
                                // height: 200,
                                // width: 150,
                                fit: BoxFit.contain,
                              )
                            : Container(
                                height: 120,
                                width: 80,
                                color: Colors.grey.shade300,
                              ),
                      ),
                      Positioned(
                        bottom: 0,
                        right: 0,
                        left: 0,
                        child: Container(
                          //  height: 20,
                          padding: EdgeInsets.all(5),
                          color: Colors.black.withValues(alpha: .5),
                          child: Column(
                            crossAxisAlignment: .center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                widget.userLibrary!.book.title ?? 'No Title',
                                maxLines: 2,
                                style: context.text.bodySmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                                textAlign: .center,
                              ),
                              Text(
                                widget.userLibrary!.totalPages?.toString() ??
                                    '',
                                maxLines: 2,
                                style: context.text.bodySmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                                overflow: TextOverflow.ellipsis,
                                textAlign: .center,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: 10),
                LinearProgressIndicator(
                  value: widget.userLibrary!.progress,
                  color: context.colors.accent,
                  backgroundColor: context.colors.accentSoft,
                ),
              ],
            ),
          )
        : Container(
            width: double.infinity,
            height: 120,
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(25),
              color: context.colors.surface,
            ),
            alignment: .center,
            child: Column(
              mainAxisSize: .min,
              children: [Text("No books in your library")],
            ),
          );
  }
}
