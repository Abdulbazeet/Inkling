import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/helper.dart';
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
                                ? () {}
                                : () async {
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
