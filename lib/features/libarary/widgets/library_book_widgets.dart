import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:inkling/common/app_theme.dart';
import 'package:inkling/models/user_library.dart';

class LibraryBookWidgets extends StatefulWidget {
  // final List<int> selectedIndex;
  final bool isSelected;
  final UserLibrary? userLibrary;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  LibraryBookWidgets({
    super.key,
    this.userLibrary,
    this.isSelected = false,
    this.onTap,
    this.onLongPress,
  });

  @override
  State<LibraryBookWidgets> createState() => _LibraryBookWidgetsState();
}

class _LibraryBookWidgetsState extends State<LibraryBookWidgets> {
  // bool isLongClicked = true;
  // bool isSelected = false;
  @override
  Widget build(BuildContext context) {
    return widget.userLibrary != null
        ? InkWell(
            onTap: widget.onTap,
            onLongPress: widget.onLongPress,
            child: Column(
              children: [
                Expanded(
                  child: Stack(
                    children: [
                      ClipRRect(
                        child: widget.userLibrary!.book.coverUrl != null
                            ? CachedNetworkImage(
                                //  key: ValueKey(_retry),
                                imageUrl: widget.userLibrary!.book.coverUrl!,
                                fit: BoxFit.contain,
                                placeholder: (context, url) =>
                                    Container(color: Colors.grey.shade300),
                                errorWidget: (context, url, error) => InkWell(
                                  // onTap: () => setState(() => _retry++),
                                  child: Container(
                                    color: Colors.grey.shade300,
                                    alignment: Alignment.center,
                                    child: const Icon(Icons.refresh),
                                  ),
                                ),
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
                      if (widget.isSelected == true)
                        Positioned.fill(
                          child: Container(
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: .5),
                            ),
                            alignment: .center,
                            child: Icon(Icons.check_circle),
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
