import 'dart:convert';

import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/service/books_notifier.dart';
import 'package:inkling/config/service/cache_keys.dart';
import 'package:inkling/config/service/cache_repository.dart';
import 'package:inkling/config/service/library_notifier.dart';
import 'package:inkling/config/service/streaks_notifier.dart';
import 'package:inkling/config/service/user_preference_notifier.dart';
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

class _HomeScreenState extends ConsumerState<HomeScreen>
    with WidgetsBindingObserver {
  bool reached = false;
  static const double _barHeight = 64;
  static const double _sheetTop = 304;

  final ScrollController _scroll = ScrollController();
  final ValueNotifier<double> _offset = ValueNotifier<double>(0);

  late final Future<String> _initialFuture = character();

  Future<String> character() async {
    final cache = ref.read(cacheRepositoryProvider);
    final user = await cache.get(CacheKeys.userData);

    if (user == null) return 'U';

    final users = Users.fromJson(user);
    final email = users.email;

    if (email == null || email.isEmpty) return 'U';

    return email[0].toUpperCase();
  }

  int get goal =>
      (int.tryParse(ref.read(userPreferenceProvider).value?.daily_goal ?? '') ??
              20)
          .clamp(1, 1440)
          .toInt();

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
  Map<String, int> daySeconds = {};
  Set<String> completedDays = {};
  Future<void> _checkGoal() async {
    await ref.read(userPreferenceProvider.future);
    final days = await ref.read(readingRepositoryProvider).secondsByDate();
    final cache = ref.read(cacheRepositoryProvider);

    final today = DateTime.now().toIso8601String().substring(0, 10);
    final todayMinutes = (days[today] ?? 0) ~/ 60;
    final currentGoal = goal;

    final stored = await cache.get(CacheKeys.completedDays);
    final done = <String>{
      if (stored != null) ...List<String>.from(jsonDecode(stored) as List),
    };

    var changed = false;
    if (stored == null) {
      // First run after this update: keep the days already done at the current goal.
      for (final e in days.entries) {
        if (e.value >= currentGoal * 60) changed |= done.add(e.key);
      }
    }
    if (todayMinutes >= currentGoal) changed |= done.add(today);

    if (stored == null || changed) {
      await cache.save(CacheKeys.completedDays, jsonEncode(done.toList()));
    }

    if (!mounted) return;

    setState(() {
      daySeconds = days;
      completedDays = done;
      minutes = todayMinutes;
      reached = todayMinutes >= currentGoal;
    });

    if (reached) ref.read(streaksProvider.notifier).goalReached();
  }

  int _streakFrom(Set<String> done) {
    String key(DateTime d) =>
        DateTime(d.year, d.month, d.day).toIso8601String().substring(0, 10);

    var day = DateTime.now();
    // Today not done yet? The streak is still alive if yesterday was done.
    if (!done.contains(key(day))) {
      day = DateTime(day.year, day.month, day.day - 1);
    }

    var count = 0;
    while (done.contains(key(day))) {
      count++;
      day = DateTime(day.year, day.month, day.day - 1);
    }
    return count;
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
    ref.read(libraryProvider.notifier).refresh();
    WidgetsBinding.instance.addObserver(this);
    ref.listenManual(libraryProvider, (previous, next) => _checkGoal());
    ref.listenManual(userPreferenceProvider, (previous, next) => _checkGoal());
    ref
        .read(readingRepositoryProvider)
        .syncReadingDays()
        .then((_) => _checkGoal())
        .catchError((e) {
          debugPrint('syncReadingDays failed: $e');
        });
    // ref.listenManual(libraryProvider, (previous, next) => _checkGoal());
    // _checkGoal();
  }

  @override
  void dispose() {
    _scroll.dispose();
    _offset.dispose();
    WidgetsBinding.instance.removeObserver(this);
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
        // const Text("See all"),
      ],
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) async {
    if (state != AppLifecycleState.resumed) return;
    try {
      await ref.read(readingRepositoryProvider).syncReadingDays();
    } catch (_) {}
    await ref.read(libraryProvider.notifier).refresh();
    if (!mounted) return;
    ref.invalidate(streaksProvider);
    _checkGoal();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(userPreferenceProvider);
    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final sheetTop = _sheetTop;
            final heroHeight = sheetTop + 40;
            final collapseDistance = (sheetTop - _barHeight)
                .clamp(1.0, double.infinity)
                .toDouble();

            return Stack(
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: heroHeight,
                  child: StreakWidget(
                    completedDays: completedDays,
                    offset: _offset,
                    sheetTop: sheetTop,
                    barHeight: _barHeight,
                    collapseDistance: collapseDistance,
                    goal: goal,
                    minutes: minutes,
                    reached: reached,
                    daySeconds: daySeconds,
                  ),
                ),

                Positioned.fill(
                  child: CustomScrollView(
                    controller: _scroll,
                    physics: const BouncingScrollPhysics(),
                    slivers: [
                      SliverToBoxAdapter(child: SizedBox(height: sheetTop)),
                      DecoratedSliver(
                        decoration: BoxDecoration(
                          color: context.colors.bg,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(30),
                          ),
                        ),
                        sliver: SliverPadding(
                          padding: const EdgeInsets.fromLTRB(20, 20, 20, 120),
                          sliver: SliverList(
                            delegate: SliverChildListDelegate([
                              // const RecapWidget(),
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

                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  height: _barHeight,
                  child: ValueListenableBuilder<double>(
                    valueListenable: _offset,
                    builder: (context, offset, _) {
                      final hour = DateTime.now().hour;
                      final greeting = hour < 12
                          ? 'Good morning'
                          : hour < 17
                          ? 'Good afternoon'
                          : 'Good evening';
                      final saved =
                          ref.watch(streaksProvider).value?.displayStreak ?? 0;
                      final computed = _streakFrom(completedDays);
                      final streak = computed > saved ? computed : saved;
                      final t = (offset / collapseDistance)
                          .clamp(0.0, 1.0)
                          .toDouble();
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        decoration: BoxDecoration(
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
                            const SizedBox(width: 12),
                            Expanded(
                              child: Stack(
                                alignment: Alignment.centerLeft,
                                children: [
                                  Opacity(
                                    opacity: 1 - t,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          greeting.toUpperCase(),
                                          style: context.text.labelSmall
                                              ?.copyWith(
                                                color: context
                                                    .colors
                                                    .textPrimary
                                                    .withValues(alpha: .8),
                                                letterSpacing: 1,
                                              ),
                                        ),
                                        Text(
                                          'Your Library',
                                          style: context.text.bodyMedium
                                              ?.copyWith(
                                                color:
                                                    context.colors.textPrimary,
                                                fontWeight: FontWeight.w800,
                                              ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Opacity(
                                    opacity: t,
                                    child: Center(
                                      child: Text(
                                        "$minutes / $goal min",
                                        style: AppType.headline(
                                          context.colors.textPrimary,
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Opacity(
                              opacity: 1 - t,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 6,
                                ),
                                decoration: BoxDecoration(
                                  color: context.colors.textPrimary.withValues(
                                    alpha: .15,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  '🔥 $streak ${streak == 1 ? 'Day' : 'Days'}',
                                  style: context.text.labelMedium?.copyWith(
                                    color: context.colors.textPrimary,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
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
