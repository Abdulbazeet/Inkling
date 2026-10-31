import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/service/library_notifier.dart';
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

  @override
  Widget build(BuildContext context) {
    final libraryAsync = ref.watch(libraryProvider);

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

    final isFirstLoad = libraryAsync.isLoading && !libraryAsync.hasValue;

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
                            onPressed: () {},
                            label: Text("Add Book"),
                            icon: Icon(Icons.add),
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

                    if (isFirstLoad)
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.only(top: 40),
                          child: Center(child: CircularProgressIndicator()),
                        ),
                      )
                    else if (books.isEmpty)
                      SliverToBoxAdapter(
                        child: Column(
                          mainAxisSize: .max,
                          mainAxisAlignment: .center,
                          children: [LibraryBookWidgets()],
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
                        itemCount: books.length,
                        itemBuilder: (context, bookIndex) {
                          return LibraryBookWidgets(
                            userLibrary: books[bookIndex],
                          );
                        },
                      ),
                  ],
                ),
              ),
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
