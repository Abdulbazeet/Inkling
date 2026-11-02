import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/service/books_notifier.dart';
import 'package:inkling/config/service/cache_keys.dart';
import 'package:inkling/config/service/cache_repository.dart';
import 'package:inkling/config/service/library_notifier.dart';
import 'package:inkling/features/home/widgets/book_row_loading.dart';
import 'package:inkling/features/home/widgets/book_row_widget.dart';
import 'package:inkling/features/home/widgets/continue_reading_widget.dart'
    show ContinueReadingWidget;
import 'package:inkling/features/home/widgets/recap_widget.dart';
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
  static const double _barHeight = 64;
  static const double _heroFactor = 0.30;
  static const double _sheetFactor = 0.27;

  final ScrollController _scroll = ScrollController();
  final ValueNotifier<double> _offset = ValueNotifier<double>(0);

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

    if (prefs == null) return "/ 20 min";

    final preference = UserPreference.fromJson(prefs);
    setState(() {
      this.prefs = preference;
    });
    return "/ ${preference.daily_goal} min";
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
  int streak = 0;
  Map<String, int> daySeconds = {};

  Future<void> _checkGoal() async {
    await _goalFuture;
    final days = await ref.read(readingRepositoryProvider).secondsByDate();
    final goalSeconds =
        (int.tryParse(prefs?.daily_goal ?? '') ?? 20).clamp(1, 1440).toInt() *
        60;

    var cursor = DateTime.now();
    if ((days[cursor.toIso8601String().substring(0, 10)] ?? 0) < goalSeconds) {
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }

    var count = 0;
    while ((days[cursor.toIso8601String().substring(0, 10)] ?? 0) >=
        goalSeconds) {
      count++;
      cursor = DateTime(cursor.year, cursor.month, cursor.day - 1);
    }

    if (!mounted) return;

    setState(() {
      daySeconds = days;
      minutes =
          (days[DateTime.now().toIso8601String().substring(0, 10)] ?? 0) ~/ 60;
      reached = minutes * 60 >= goalSeconds;
      streak = count;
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
    ref.listenManual(libraryProvider, (previous, next) => _checkGoal());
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
                  child: ValueListenableBuilder<double>(
                    valueListenable: _offset,
                    builder: (context, offset, _) {
                      final t = (offset / collapseDistance)
                          .clamp(0.0, 1.0)
                          .toDouble();
                      final goal = (int.tryParse(prefs?.daily_goal ?? '') ?? 20)
                          .clamp(1, 1440)
                          .toInt();
                      final today = DateTime.now();
                      final todayDate = DateTime(
                        today.year,
                        today.month,
                        today.day,
                      );
                      final weekStart = DateTime(
                        today.year,
                        today.month,
                        today.day - today.weekday + 1,
                      );
                      final contentHeight = sheetTop - _barHeight - 24;
                      final ringSize = contentHeight
                          .clamp(70.0, 104.0)
                          .toDouble();
                      final light = context.colors.textPrimary;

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
                            child: SizedBox(
                              height: contentHeight,
                              child: Align(
                                alignment: Alignment.topCenter,
                                child: SingleChildScrollView(
                                  padding: const EdgeInsets.only(top: 12),
                                  physics: const NeverScrollableScrollPhysics(),
                                  child: Row(
                                    children: [
                                      SizedBox(
                                        height: ringSize,
                                        width: ringSize,
                                        child: Stack(
                                          alignment: Alignment.center,
                                          children: [
                                            SizedBox.expand(
                                              child: TweenAnimationBuilder<double>(
                                                tween: Tween<double>(
                                                  begin: 0,
                                                  end: (minutes / goal)
                                                      .clamp(0.0, 1.0)
                                                      .toDouble(),
                                                ),
                                                duration: const Duration(
                                                  milliseconds: 700,
                                                ),
                                                curve: Curves.easeOutCubic,
                                                builder: (context, value, _) {
                                                  return CircularProgressIndicator(
                                                    value: value,
                                                    strokeWidth: 10,
                                                    strokeCap: StrokeCap.round,
                                                    color: light,
                                                    backgroundColor: light
                                                        .withValues(alpha: .25),
                                                  );
                                                },
                                              ),
                                            ),
                                            reached
                                                ? Icon(
                                                    Icons.check_rounded,
                                                    size: ringSize * 0.44,
                                                    color: light,
                                                  )
                                                : Column(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      Text(
                                                        '$minutes',
                                                        style:
                                                            AppType.headline(
                                                              light,
                                                            ).copyWith(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w800,
                                                            ),
                                                      ),
                                                      Text(
                                                        '/ $goal min',
                                                        style: context
                                                            .text
                                                            .bodySmall
                                                            ?.copyWith(
                                                              color: light
                                                                  .withValues(
                                                                    alpha: .9,
                                                                  ),
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                            ),
                                                      ),
                                                    ],
                                                  ),
                                          ],
                                        ),
                                      ),
                                      const SizedBox(width: 18),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.center,
                                          children: [
                                            Text(
                                              "TODAY'S READING",
                                              style: context.text.labelSmall
                                                  ?.copyWith(
                                                    color: light.withValues(
                                                      alpha: .85,
                                                    ),
                                                    fontWeight: FontWeight.w800,
                                                    letterSpacing: 1.2,
                                                  ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              reached
                                                  ? 'Goal reached!'
                                                  : '${goal - minutes} min to go',
                                              style: AppType.subhead(light)
                                                  .copyWith(
                                                    fontSize: 22,
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                            const SizedBox(height: 12),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: List.generate(7, (i) {
                                                  final day = DateTime(
                                                    weekStart.year,
                                                    weekStart.month,
                                                    weekStart.day + i,
                                                  );
                                                  final done =
                                                      (daySeconds[day
                                                              .toIso8601String()
                                                              .substring(
                                                                0,
                                                                10,
                                                              )] ??
                                                          0) >=
                                                      goal * 60;

                                                  return Container(
                                                    height: 28,
                                                    width: 28,
                                                    margin:
                                                        const EdgeInsets.symmetric(
                                                          horizontal: 3,
                                                        ),
                                                    alignment: Alignment.center,
                                                    decoration: BoxDecoration(
                                                      shape: BoxShape.circle,
                                                      color: done
                                                          ? light
                                                          : light.withValues(
                                                              alpha: .15,
                                                            ),
                                                      border: day == todayDate
                                                          ? Border.all(
                                                              color: light,
                                                              width: 2,
                                                            )
                                                          : null,
                                                    ),
                                                    child: done
                                                        ? Icon(
                                                            Icons.check_rounded,
                                                            size: 17,
                                                            color: context
                                                                .colors
                                                                .accent,
                                                          )
                                                        : Text(
                                                            'MTWTFSS'[i],
                                                            style: context
                                                                .text
                                                                .labelSmall
                                                                ?.copyWith(
                                                                  color: light.withValues(
                                                                    alpha:
                                                                        day.isAfter(
                                                                          todayDate,
                                                                        )
                                                                        ? .5
                                                                        : .95,
                                                                  ),
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w800,
                                                                ),
                                                          ),
                                                  );
                                                }),
                                              ),
                                            ),
                                            const SizedBox(height: 12),
                                            FittedBox(
                                              fit: BoxFit.scaleDown,
                                              child: Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                      horizontal: 14,
                                                      vertical: 7,
                                                    ),
                                                decoration: BoxDecoration(
                                                  color: light.withValues(
                                                    alpha: .2,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(20),
                                                ),
                                                child: Text(
                                                  streak == 0
                                                      ? 'Read today to start a streak'
                                                      : '🔥 $streak-day streak',
                                                  style: context.text.bodySmall
                                                      ?.copyWith(
                                                        color: light,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                      ),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    },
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
