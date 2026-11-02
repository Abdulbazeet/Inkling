import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/service/books_notifier.dart';
import 'package:inkling/config/service/cache_keys.dart';
import 'package:inkling/config/service/cache_repository.dart';
import 'package:inkling/features/home/widgets/book_row_loading.dart';
import 'package:inkling/features/home/widgets/book_row_widget.dart';
import 'package:inkling/features/home/widgets/continue_reading_widget.dart'
    show ContinueReadingWidget;
import 'package:inkling/features/home/widgets/recap_widget.dart';
import 'package:inkling/features/home/widgets/streak_widget.dart';
import 'package:inkling/features/reader/services/reading_repository.dart';
import 'package:inkling/models/books.dart';
import 'package:inkling/models/user_prefrence.dart';
import 'package:inkling/models/users.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool reached = false;
  UserPreference? prefs;
  static const double _barHeight = 64; // the app bar that stays on top
  static const double _heroFactor =
      0.32; // hero height as a share of the screen
  static const double _sheetFactor = 0.27; // where the sheet starts

  final ScrollController _scroll = ScrollController();
  final ValueNotifier<double> _offset = ValueNotifier<double>(0);

  // Created once so scrolling never re-reads the cache.
  late final Future<String> _initialFuture = character();
  late final Future<String> _goalFuture = dailyGoal();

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
    setState(() {
      this.prefs = preference;
    });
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

  int minutes = 0;
  Future<void> _checkGoal() async {
    await _goalFuture;
    final seconds = await ref.read(readingRepositoryProvider).todaySeconds();
    final goal = int.tryParse(prefs?.daily_goal ?? '') ?? 20;
    if (!mounted) return;

    setState(() {
      minutes = seconds ~/ 60;
      reached = minutes >= goal;
    });
  }

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      _offset.value = _scroll.hasClients && _scroll.offset > 0
          ? _scroll.offset
          : 0;
    });
    _loadBooks();
    _checkGoal();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _offset.dispose();
    super.dispose();
  }

  Widget _sectionHeader(String title) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: context.text.bodyLarge?.copyWith(
            fontWeight: FontWeight.bold,
            fontSize: 21,
          ),
        ),
        const Text("See all"),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final h = constraints.maxHeight;
            final heroHeight = h * _heroFactor;
            final sheetTop = h * _sheetFactor;
            // Scroll distance until the sheet's top reaches the bar.
            final collapseDistance = (sheetTop - _barHeight)
                .clamp(1.0, double.infinity)
                .toDouble();

            return Stack(
              children: [
                // 1. HERO (behind everything). Fades and drifts up while scrolling.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: heroHeight,
                  child: ValueListenableBuilder<double>(
                    valueListenable: _offset,
                    builder: (context, offset, _) {
                      final t = (offset / collapseDistance)
                          .clamp(0.0, 1.0)
                          .toDouble();
                      return Container(
                        width: double.infinity,
                        padding: const EdgeInsets.fromLTRB(
                          20,
                          _barHeight,
                          20,
                          0,
                        ),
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
                        child: Opacity(
                          opacity: (1 - t * 1.6).clamp(0.0, 1.0).toDouble(),
                          child: Transform.translate(
                            offset: Offset(0, -offset * 0.35),
                            // Only prevents overflow errors on small screens.
                            child: SingleChildScrollView(
                              physics: const NeverScrollableScrollPhysics(),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Text(
                                    "Today's reading",
                                    style: AppType.subhead(
                                      context.colors.textPrimary,
                                    ),
                                  ),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text(
                                        '$minutes ',
                                        style: AppType.heroNumber(
                                          context.colors.textPrimary,
                                        ),
                                      ),

                                      FutureBuilder<String>(
                                        future: _goalFuture,
                                        builder: (context, snapshot) {
                                          final text =
                                              snapshot.connectionState ==
                                                  ConnectionState.waiting
                                              ? '-'
                                              : snapshot.data ?? '-';
                                          return Text(
                                            text,
                                            style:
                                                AppType.subhead(
                                                  context.colors.textPrimary,
                                                ).copyWith(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                            textAlign: TextAlign.center,
                                          );
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
                                  const StreakWidget(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),

                // 2. SCROLLING SHEET (custom scroll view over the hero).
                Positioned.fill(
                  child: CustomScrollView(
                    controller: _scroll,
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      // Empty space so the hero shows through at the start.
                      SliverToBoxAdapter(child: SizedBox(height: sheetTop)),
                      DecoratedSliver(
                        decoration: BoxDecoration(
                          color: context.colors.bg,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(30),
                          ),
                        ),
                        sliver: SliverPadding(
                          // Bottom space keeps the last row above the floating tab bar.
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              const RecapWidget(),
                              const SizedBox(height: 30),
                              _sectionHeader("Continue reading"),
                              const SizedBox(height: 10),
                              const ContinueReadingWidget(),
                              const SizedBox(height: 30),
                              _sectionHeader("Trending books"),
                              trendingBooks == null
                                  ? const BookRowLoading()
                                  : BookRowWidget(books: trendingBooks!),
                              const SizedBox(height: 30),
                              _sectionHeader("Popular books"),
                              popularBooks == null
                                  ? const BookRowLoading()
                                  : BookRowWidget(books: popularBooks!),
                            ]),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // 3. APP BAR (always on top): avatar, daily goal in the middle, bell.
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: _barHeight,
                  child: ValueListenableBuilder<double>(
                    valueListenable: _offset,
                    builder: (context, offset, _) {
                      final t = (offset / collapseDistance)
                          .clamp(0.0, 1.0)
                          .toDouble();
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
                          // Transparent at the top, solid accent once you scroll.
                          color: Color.lerp(
                            context.colors.accent.withValues(alpha: 0),
                            context.colors.accent,
                            t,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .25 * t),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            GestureDetector(
                              onTap: () {},
                              child: Container(
                                height: 50,
                                width: 55,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: const Color.fromARGB(
                                    255,
                                    218,
                                    123,
                                    85,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: FutureBuilder<String>(
                                  future: _initialFuture,
                                  builder: (context, snapshot) {
                                    final letter =
                                        snapshot.connectionState ==
                                            ConnectionState.waiting
                                        ? '-'
                                        : snapshot.data ?? 'U';
                                    return Text(
                                      letter,
                                      style: AppType.wordmark(
                                        context.colors.textPrimary,
                                      ),
                                      textAlign: TextAlign.center,
                                    );
                                  },
                                ),
                              ),
                            ),
                            // Daily goal in the middle, appears as the hero collapses.
                            Expanded(
                              child: Opacity(
                                opacity: t,
                                child: Center(
                                  child: FutureBuilder<String>(
                                    future: _goalFuture,
                                    builder: (context, snapshot) {
                                      return Text(
                                        "$minutes ${snapshot.data ?? ''}",
                                        style: AppType.headline(
                                          context.colors.textPrimary,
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
                                padding: const EdgeInsets.all(15),
                                height: 50,
                                width: 55,
                                decoration: BoxDecoration(
                                  color: const Color.fromARGB(
                                    255,
                                    218,
                                    123,
                                    85,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: SvgPicture.asset(
                                  'assets/svgs/icons/bell.svg',
                                  colorFilter: ColorFilter.mode(
                                    context.colors.bg,
                                    BlendMode.srcIn,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
