import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:inkling/common/app_theme.dart';
import 'package:inkling/config/service/streaks_notifier.dart';

class StreakWidget extends ConsumerWidget {
  final ValueListenable<double> offset;
  final double sheetTop;
  final double barHeight;
  final double collapseDistance;
  final int goal;
  final int minutes;
  final bool reached;
  final Map<String, int> daySeconds;

  const StreakWidget({
    super.key,
    required this.offset,
    required this.sheetTop,
    required this.barHeight,
    required this.collapseDistance,
    required this.goal,
    required this.minutes,
    required this.reached,
    required this.daySeconds,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final streak = ref.watch(streaksProvider).value?.displayStreak ?? 0;
    final today = DateTime.now();
    final todayDate = DateTime(today.year, today.month, today.day);
    final weekStart = DateTime(
      today.year,
      today.month,
      today.day - today.weekday + 1,
    );
    final contentHeight = sheetTop - barHeight - 24;
    final ringSize = contentHeight.clamp(70.0, 104.0).toDouble();
    final light = context.colors.textPrimary;
    final weekDone = List.generate(
      7,
      (i) =>
          (daySeconds[DateTime(
                weekStart.year,
                weekStart.month,
                weekStart.day + i,
              ).toIso8601String().substring(0, 10)] ??
              0) >=
          goal * 60,
    );
    final doneCount = weekDone.where((d) => d).length;

    return ValueListenableBuilder<double>(
      valueListenable: offset,
      builder: (context, offsetValue, _) {
        final t = (offsetValue / collapseDistance).clamp(0.0, 1.0).toDouble();

  return Container(
          width: double.infinity,
          padding: EdgeInsets.fromLTRB(20, barHeight, 20, 0),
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
              offset: Offset(0, -offsetValue * 0.35),
              child: SizedBox(
                height: contentHeight,
                child: SingleChildScrollView(
                  padding: const EdgeInsets.only(top: 4),
                  physics: const NeverScrollableScrollPhysics(),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: light.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: light.withValues(alpha: .2)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            SizedBox(
                              height: 64,
                              width: 64,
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
                                          strokeWidth: 6,
                                          strokeCap: StrokeCap.round,
                                          color: light,
                                          backgroundColor: light.withValues(
                                            alpha: .25,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                  reached
                                      ? Icon(Icons.check_rounded, color: light)
                                      : Column(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Text(
                                              '$minutes',
                                              style: AppType.headline(light)
                                                  .copyWith(
                                                    fontWeight: FontWeight.w800,
                                                  ),
                                            ),
                                            Text(
                                              '/ $goal M',
                                              style: context.text.labelSmall
                                                  ?.copyWith(
                                                    color: light.withValues(
                                                      alpha: .85,
                                                    ),
                                                  ),
                                            ),
                                          ],
                                        ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    "TODAY'S READING",
                                    style: context.text.labelSmall?.copyWith(
                                      color: light.withValues(alpha: .85),
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    reached
                                        ? 'Goal reached!'
                                        : '${goal - minutes} mins to go',
                                    style: AppType.subhead(light).copyWith(
                                      fontSize: 20,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  Text(
                                    reached
                                        ? 'Great job, your streak is safe.'
                                        : 'Read ${goal - minutes} more min to hit your daily goal.',
                                    style: context.text.bodySmall?.copyWith(
                                      color: light.withValues(alpha: .8),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        Divider(height: 1, color: light.withValues(alpha: .2)),
                        const SizedBox(height: 10),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Weekly streak',
                              style: context.text.labelSmall?.copyWith(
                                color: light.withValues(alpha: .85),
                              ),
                            ),
                            Text(
                              '$doneCount / 7 days',
                              style: context.text.labelSmall?.copyWith(
                                color: light,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: List.generate(7, (i) {
                            final day = DateTime(
                              weekStart.year,
                              weekStart.month,
                              weekStart.day + i,
                            );
                            return Column(
                              children: [
                                Text(
                                  'MTWTFSS'[i],
                                  style: context.text.labelSmall?.copyWith(
                                    color: light.withValues(alpha: .7),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Container(
                                  height: 28,
                                  width: 28,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: weekDone[i]
                                        ? light
                                        : light.withValues(alpha: .15),
                                    border: day == todayDate
                                        ? Border.all(color: light, width: 2)
                                        : null,
                                  ),
                                  child: weekDone[i]
                                      ? Icon(
                                          Icons.check_rounded,
                                          size: 17,
                                          color: context.colors.accent,
                                        )
                                      : null,
                                ),
                              ],
                            );
                          }),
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
    );
  }
}
