import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/service/books_notifier.dart';
import 'package:inkling/features/search/screen/loading_search.dart';
import 'package:inkling/features/search/widgets/list_search.dart';
import 'package:inkling/models/books.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SearchScreen extends ConsumerStatefulWidget {
  const SearchScreen({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final text = TextEditingController();

  List<Book>? trendingBooks;
  List<Book>? bookResults;
  final _scroll = ScrollController();
  int _page = 1;
  String _query = '';
  bool _hasMore = true;
  bool _isLoadingMore = false;

  Future<void> _loadBooks() async {
    try {
      await ref.read(bookNotifierProvider.future);

      final notifier = ref.read(bookNotifierProvider.notifier);

      final trending = await notifier.fetchTrendingBooks();

      if (!mounted) return;

      setState(() {
        trendingBooks = trending;
      });
    } catch (e, st) {
      debugPrint('Failed to load books: $e');
      debugPrintStack(stackTrace: st);
    }
  }

void _onScroll() {
    if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 300) {
      _loadMore();
    }
  }

  Future<void> _loadMore() async {
    if (isMainScreen ||
        isSearching ||
        _isLoadingMore ||
        !_hasMore ||
        bookResults == null) {
      return;
    }

    final query = _query;
    setState(() => _isLoadingMore = true);

    try {
      final more = await ref
          .read(bookNotifierProvider.notifier)
          .searchBooks(title: query, page: _page + 1);

      if (!mounted || query != _query) return;

      setState(() {
        _page++;
        final seen = bookResults!.map((b) => b.openLibraryWorkId).toSet();
        bookResults = [
          ...bookResults!,
          ...more.where(
            (b) =>
                b.openLibraryWorkId == null ||
                !seen.contains(b.openLibraryWorkId),
          ),
        ];
        if (more.length < 20) _hasMore = false;
        _isLoadingMore = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoadingMore = false);
    }
  }
  bool isSearching = false;
  bool isMainScreen = true;
  @override
  void initState() {
    super.initState();
    _loadBooks();
    text.addListener(() {
      setState(() {});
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
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: .start,
                    children: [
                      Text('Search Books', style: context.text.displayMedium),
                      SizedBox(height: 20),
                      TextField(
                        controller: text,
                        decoration: InputDecoration(
                          hintText: 'Search for books...',
                          suffixIcon: text.text.isNotEmpty
                              ? IconButton(
                                  onPressed: () {
                                    text.clear();
                                  },
                                  icon: Icon(Icons.close),
                                )
                              : null,
                        ),
                        onSubmitted: (_) async {
                          setState(() {
                            isSearching = true;
                            isMainScreen = false;
                          });

                          final notifier = ref.read(
                            bookNotifierProvider.notifier,
                          );
                          final results = await notifier.searchBooks(
                            title: text.text,
                          );

                          if (!mounted) return;

                          setState(() {
                            bookResults = results;
                            isSearching = false;
                          });
                        },
                      ),
                      SizedBox(height: 20),
                      Text(
                        isMainScreen ? 'Trending books' : 'Searched results',
                        style: context.text.bodyLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 10),
                      isMainScreen
                          ? trendingBooks != null
                                ? ListSearch(books: trendingBooks!)
                                : const LoadingSearch()
                          : isSearching
                          ? LoadingSearch()
                          : ListSearch(books: bookResults!),

                      SizedBox(height: 60),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
