import 'package:book/common/app_theme.dart';
import 'package:book/config/service/books_notifier.dart';
import 'package:book/config/service/cache_keys.dart';
import 'package:book/config/service/cache_repository.dart';
import 'package:book/features/auth/service/auth_notifier.dart';
import 'package:book/features/home/widgets/book_row_loading.dart';
import 'package:book/features/home/widgets/book_row_widget.dart';
import 'package:book/features/home/widgets/continue_reading_widget.dart'
    show ContinueReadingWidget;
import 'package:book/features/home/widgets/recap_widget.dart';
import 'package:book/features/home/widgets/streak_widget.dart';
import 'package:book/models/books.dart';
import 'package:book/models/user_prefrence.dart';
import 'package:book/models/users.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  Future<String> character() async {
    final cache = ref.read(cacheRepositoryProvider);
    final user = await cache.get(CacheKeys.userData);

    if (user == null) return 'U';

    final users = Users.fromJson(user);
    final email = users.email;

    if (email == null || email.isEmpty) return 'U';

    return email[0].toUpperCase();
  }

  Future<String> dailyGoal() async {
    final cache = ref.read(cacheRepositoryProvider);
    final prefs = await cache.get(CacheKeys.userPreference);

    if (prefs == null) return "/ 20 mins";

    final preference = UserPreference.fromJson(prefs);
    return "/ ${preference.daily_goal}mins";
  }

  List<Book>? trendingBooks;
  List<Book>? popularBooks;

  Future<void> _loadBooks() async {
    try {
      await ref.read(bookNotifierProvider.future);

      final notifier = ref.read(bookNotifierProvider.notifier);

      final results = await Future.wait([
        notifier.fetchTrendingBooks(),
        notifier.fetchPopularBooks(),
      ]);

      if (!mounted) return;

      setState(() {
        trendingBooks = results[0];
        popularBooks = results[1];
      });
    } catch (e, st) {
      debugPrint('Failed to load books: $e');
      debugPrintStack(stackTrace: st);
    }
  }

  @override
  void initState() {
    super.initState();
    _loadBooks();
  }

  @override
  Widget build(BuildContext context) {
    var height = MediaQuery.of(context).size.height;

    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                width: double.infinity,
                height: height * 0.30,
                padding: EdgeInsets.all(20).copyWith(bottom: 0),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      context.colors.accent,

                      context.colors.accent.withValues(alpha: .7),
                    ],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: .center,
                  children: [
                    Row(
                      mainAxisAlignment: .spaceBetween,
                      children: [
                        GestureDetector(
                          onTap: () {},
                          child: Container(
                            height: 50,
                            width: 55,
                            alignment: Alignment.center,
                            //  padding: const EdgeInsets.all(15),
                            decoration: BoxDecoration(
                              color: const Color.fromARGB(255, 218, 123, 85),
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: SizedBox.expand(
                              child: FutureBuilder<String>(
                                future: character(),
                                builder: (context, snapshot) {
                                  final character =
                                      snapshot.connectionState ==
                                          ConnectionState.waiting
                                      ? '-'
                                      : snapshot.data ?? 'U';

                                  return Center(
                                    child: Text(
                                      character,
                                      style: AppType.wordmark(
                                        context.colors.textPrimary,
                                      ),
                                      textAlign: TextAlign.center,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),

                        GestureDetector(
                          onTap: () {},
                          child: Container(
                            padding: EdgeInsets.all(15),
                            height: 50,
                            width: 55,
                            decoration: BoxDecoration(
                              color: Color.fromARGB(255, 218, 123, 85),

                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: SvgPicture.asset(
                              'assets/svgs/icons/bell.svg',
                              color: context.colors.bg,
                            ),
                          ),
                        ),
                      ],
                    ),
                    //  SizedBox(height: 10),
                    Text(
                      "Today's reading",
                      style: AppType.subhead(context.colors.textPrimary),
                    ),
                    // SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: .center,

                      children: [
                        Text(
                          "0 ",
                          style: AppType.heroNumber(context.colors.textPrimary),
                        ),
                        FutureBuilder<String>(
                          future: dailyGoal(),
                          builder: (context, snapshot) {
                            final character =
                                snapshot.connectionState ==
                                    ConnectionState.waiting
                                ? '-'
                                : snapshot.data ?? '-';

                            return Center(
                              child: Text(
                                character,
                                style: AppType.subhead(
                                  context.colors.textPrimary,
                                ).copyWith(fontWeight: .bold),
                                textAlign: TextAlign.center,
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    SizedBox(height: 20),
                    StreakWidget(),
                  ],
                ),
              ),
            ),
            Positioned.fill(
              top: height * 0.25,
              child: Container(
                //  height: double.infinity,
                padding: EdgeInsets.all(20),
                width: double.infinity,
                decoration: BoxDecoration(
                  color: context.colors.bg,
                  borderRadius: BorderRadius.horizontal(
                    left: Radius.circular(30),
                    right: Radius.circular(30),
                  ),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      RecapWidget(),
                      SizedBox(height: 30),
                      Row(
                        mainAxisAlignment: .spaceBetween,
                        children: [
                          Text(
                            "Continue reading",
                            style: context.text.bodyLarge?.copyWith(
                              fontWeight: .bold,
                            ),
                          ),
                          Text("See all"),
                        ],
                      ),
                      SizedBox(height: 10),
                      ContinueReadingWidget(),
                      SizedBox(height: 30),
                      Row(
                        mainAxisAlignment: .spaceBetween,
                        children: [
                          Text(
                            "Trending books",
                            style: context.text.bodyLarge?.copyWith(
                              fontWeight: .bold,
                            ),
                          ),
                          Text("See all"),
                        ],
                      ),
                      trendingBooks == null
                          ? BookRowLoading()
                          : BookRowWidget(books: trendingBooks!),
                      SizedBox(height: 30),
                      Row(
                        mainAxisAlignment: .spaceBetween,
                        children: [
                          Text(
                            "Popular books",
                            style: context.text.bodyLarge?.copyWith(
                              fontWeight: .bold,
                            ),
                          ),
                          Text("See all"),
                        ],
                      ),
                      popularBooks == null
                          ? BookRowLoading()
                          : BookRowWidget(books: popularBooks!),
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
