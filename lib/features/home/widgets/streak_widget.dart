import 'package:inkling/common/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class StreakWidget extends ConsumerStatefulWidget {
  const StreakWidget({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _StreakWidgetState();
}

class _StreakWidgetState extends ConsumerState<StreakWidget> {
  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        mainAxisAlignment: .spaceBetween,
        children: [
          Column(
            crossAxisAlignment: .start,
            mainAxisSize: .min,
            children: [
              Text(
                "Streak",
                style: AppType.subhead(context.colors.textPrimary),
              ),
              Text(
                "🔥 5 days",
                style: AppType.body(context.colors.textPrimary)
                    .copyWith(fontWeight: .bold, fontSize: 18),
              ),
            ],
          ),
          VerticalDivider(
            color: context.colors.textPrimary,
            thickness: 1,
            width: 1,
          ),
          Column(
            crossAxisAlignment: .end,
            mainAxisSize: .min,
            children: [
              Text(
                "Current page",
                style: AppType.subhead(context.colors.textPrimary)
                    .copyWith(fontWeight: .normal),
              ),
              Text(
                "224",
                style: AppType.body(context.colors.textPrimary)
                    .copyWith(fontWeight: .bold, fontSize: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
