import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:file_picker/file_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/helper.dart';
import 'package:inkling/config/service/books_notifier.dart';
import 'package:inkling/config/service/cache_keys.dart';
import 'package:inkling/config/service/library_notifier.dart';
import 'package:inkling/config/widget/snack_bar.dart';
import 'package:inkling/features/libarary/widgets/library_book_widgets.dart';
import 'package:inkling/models/user_library.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class LibraryScreen extends ConsumerStatefulWidget {
  const LibraryScreen({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  List<String> types = ['All', 'Reading', 'Finished'];
  int index = 0;
  // bool load = true;

  List<UserLibrary>? allBookss;
  bool showsnackBar = false;

  void showBooks() {
    final libraryAsync = ref.read(libraryProvider);
    if (!libraryAsync.hasValue) return;

    final allBooks = libraryAsync.value ?? <UserLibrary>[];
    final currentlyReadingBooks = allBooks
        .where((book) => book.progress > 0 && !book.isFinished)
        .toList();
    final finishedBooks = allBooks.where((book) => book.isFinished).toList();

    final books = switch (index) {
      0 => allBooks,
      1 => currentlyReadingBooks,
      _ => finishedBooks,
    };

    // final isFirstLoad = libraryAsync.isLoading && !libraryAsync.hasValue;
    setState(() {
      allBookss = books;
      // load = isFirstLoad;
    });
  }

  @override
  void initState() {
    super.initState();
    ref.listenManual(libraryProvider, fireImmediately: true, (previous, next) {
      showBooks();
    });
  }

  final Set<String> selectedIds = {};

  void toggle(UserLibrary book) {
    setState(() {
      if (!selectedIds.remove(book.id)) selectedIds.add(book.id);
    });
  }

  Future<void> showImportSheet() async {
    File? pickedFile;
    String pickedName = '';
    int pickedSize = 0;
    bool importing = false;
    String? errorText;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      isDismissible: false,
      enableDrag: false,
      backgroundColor: context.colors.bg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (context, setSheetState) {
          final hasFile = pickedFile != null;
          final primary = Theme.of(context).colorScheme.primary;

          return PopScope(
            canPop: !importing,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(context).viewPadding.bottom + 20,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.grey.withValues(alpha: .4),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          'Import a book',
                          style: context.text.titleMedium,
                        ),
                      ),
                      IconButton(
                        onPressed: importing
                            ? null
                            : () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  InkWell(
                    borderRadius: BorderRadius.circular(16),
                    onTap: importing
                        ? null
                        : () async {
                            final result = await FilePicker.platform.pickFiles(
                              type: FileType.custom,
                              allowedExtensions: ['epub'],
                            );
                            final picked = result?.files.single;

                            if (picked == null || picked.path == null) return;

                            if (!picked.path!.toLowerCase().endsWith('.epub')) {
                              setSheetState(
                                () => errorText =
                                    'Only EPUB files are supported.',
                              );
                              return;
                            }

                            setSheetState(() {
                              pickedFile = File(picked.path!);
                              pickedName = picked.name;
                              pickedSize = picked.size;
                              errorText = null;
                            });
                          },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: hasFile
                            ? primary.withValues(alpha: .08)
                            : context.colors.surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: hasFile
                              ? primary
                              : Colors.grey.withValues(alpha: .4),
                          width: hasFile ? 1.5 : 1,
                        ),
                      ),
                      child: hasFile
                          ? Row(
                              children: [
                                Icon(
                                  Icons.check_circle,
                                  color: primary,
                                  size: 32,
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        pickedName,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: context.text.titleMedium,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${(pickedSize / (1024 * 1024)).toStringAsFixed(1)} MB  •  Tap to change',
                                        style: context.text.bodySmall,
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  onPressed: importing
                                      ? null
                                      : () => setSheetState(() {
                                          pickedFile = null;
                                          pickedName = '';
                                          pickedSize = 0;
                                        }),
                                  icon: const Icon(Icons.close),
                                ),
                              ],
                            )
                          : Column(
                              children: [
                                Icon(
                                  Icons.upload_file,
                                  size: 40,
                                  color: primary,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  'Tap to choose an EPUB',
                                  style: context.text.titleMedium,
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Only .epub files are supported',
                                  style: context.text.bodySmall,
                                ),
                              ],
                            ),
                    ),
                  ),
                  if (errorText != null) ...[
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            errorText!,
                            style: const TextStyle(color: Colors.red),
                          ),
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 20),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    onPressed: importing || !hasFile
                        ? null
                        : () async {
                            setSheetState(() {
                              importing = true;
                              errorText = null;
                            });

                            try {
                              await ref
                                  .read(bookNotifierProvider.notifier)
                                  .importBook(file: pickedFile!);

                              ref.invalidate(libraryProvider);

                              if (context.mounted) Navigator.of(context).pop();
                            } catch (_) {
                              setSheetState(() {
                                importing = false;
                                errorText = 'Import failed. Check your connection and try again.';
                              });
                            }
                          },
                    child: importing
                        ? const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              SizedBox(
                                height: 18,
                                width: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 12),
                              Text('Uploading...'),
                            ],
                          )
                        : Text(hasFile ? 'Import book' : 'Select a file first'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            SizedBox.expand(
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: 20),
                child: CustomScrollView(
                  slivers: [
                    SliverAppBar(
                      actionsPadding: EdgeInsets.symmetric(horizontal: 0),
                      pinned: false,
                      floating: true,
                      snap: false,

                      title: Row(
                        mainAxisAlignment: .spaceBetween,
                        children: [
                          Text('Library', style: context.text.displayMedium),
                          ElevatedButton.icon(
                            onPressed: selectedIds.isEmpty
                                ? showImportSheet
                                : () async {
                                    final confirmed = await showDialog<bool>(
                                      context: context,
                                      builder: (dialogContext) => AlertDialog(
                                        title: Text(
                                          selectedIds.length == 1
                                              ? 'Delete this book?'
                                              : 'Delete ${selectedIds.length} books?',
                                        ),
                                        content: const Text(
                                          'This removes the book from your library and from this device. This cannot be undone.',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.of(dialogContext)
                                                    .pop(false),
                                            child: const Text('Cancel'),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.of(dialogContext)
                                                    .pop(true),
                                            style: TextButton.styleFrom(
                                              foregroundColor: Colors.red,
                                            ),
                                            child: const Text('Delete'),
                                          ),
                                        ],
                                      ),
                                    );

                                    if (confirmed != true) return;

                                    await ref
                                        .read(libraryProvider.notifier)
                                        .removeBooks({...selectedIds});
                                    setState(() {
                                      selectedIds.clear();
                                      showsnackBar = true;
                                    });
                                  },
                            label: Text(
                              selectedIds.isEmpty ? "Add Book" : "Delete",
                            ),
                            icon: selectedIds.isEmpty
                                ? Icon(Icons.add)
                                : Icon(Icons.delete),
                          ),
                        ],
                      ),
                    ),
                    SliverPersistentHeader(
                      delegate: _PinnedHeaderDelegate(
                        height: 80,
                        child: Container(
                          margin: EdgeInsets.only(top: 10, bottom: 10),
                          padding: EdgeInsets.all(5),
                          decoration: BoxDecoration(
                            color: context.colors.surface,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            children: List.generate(types.length, (index) {
                              return Expanded(
                                child: InkWell(
                                  onTap: () {
                                    setState(() {
                                      this.index = index;
                                      showBooks();
                                    });
                                  },
                                  child: Container(
                                    alignment: .center,
                                    margin: EdgeInsets.only(right: 10),
                                    decoration: BoxDecoration(
                                      color: index == this.index
                                          ? context.colors.bg
                                          : context.colors.surface,
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: Text(
                                      types[index],
                                      style: context.text.titleMedium,
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ),
                    ),

                    if (allBookss == null)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.only(top: 40),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      )
                    else if (allBookss!.isEmpty)
                      SliverToBoxAdapter(
                        child: Column(
                          mainAxisSize: .max,
                          mainAxisAlignment: .center,
                          children: [
                            LibraryBookWidgets(
                              isSelected: false,
                              //  isLongClicked: false,
                            ),
                          ],
                        ),
                      )
                    else
                      SliverGrid.builder(
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                              maxCrossAxisExtent: 180,
                              mainAxisSpacing: 10,
                              crossAxisSpacing: 10,
                              childAspectRatio: .6,
                            ),
                        itemCount: allBookss!.length,
                        itemBuilder: (context, bookIndex) {
                          final book = allBookss![bookIndex];

                          return LibraryBookWidgets(
                            userLibrary: book,
                            isSelected: selectedIds.contains(book.id),
                            onTap: () {
                              if (selectedIds.isEmpty) {
                                context.push('/reader', extra: book);
                              } else {
                                toggle(book);
                              }
                            },
                            onLongPress: () => toggle(book),
                          );
                        },
                      ),
                  ],
                ),
              ),
            ),
            if (showsnackBar)
              SnackBarWidget(
                text: "Book deleted successfully",
                backgroundColor: Colors.green,
                onDismissed: () {
                  setState(() {
                    showsnackBar = false;
                  });
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _PinnedHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double height;
  final Widget child;

  _PinnedHeaderDelegate({required this.height, required this.child});

  @override
  double get minExtent => height;

  @override
  double get maxExtent => height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return child;
  }

  @override
  bool shouldRebuild(covariant _PinnedHeaderDelegate oldDelegate) {
    return height != oldDelegate.height || child != oldDelegate.child;
  }
}
