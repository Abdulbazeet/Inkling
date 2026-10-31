import 'package:inkling/common/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/svg.dart';

class RecapWidget extends ConsumerStatefulWidget {
  const RecapWidget({super.key});

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _RecapWidgetState();
}

class _RecapWidgetState extends ConsumerState<RecapWidget> {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(20),

      decoration: BoxDecoration(
        color: context.colors.surfaceAlt,
        borderRadius: BorderRadius.circular(20),
      ),
      child: IntrinsicHeight(
        child: Row(
          mainAxisAlignment: .spaceBetween,
          children: [
            Column(
              mainAxisSize: .min,
              children: [
                Container(
                  height: 50,
                  width: 50,
                  padding: EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: context.colors.lightCard,
                    shape: BoxShape.circle,
                  ),
                  child: SvgPicture.asset(
                    "assets/svgs/icons/book-open.svg",
                    width: 40,
                    height: 40,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'Continue',
                  style: AppType.subhead(context.colors.textPrimary),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: VerticalDivider(
                color: context.colors.textPrimary.withValues(alpha: 0.3),
                thickness: 1,
                width: 1,
              ),
            ),
            Column(
              mainAxisSize: .min,
              children: [
                Container(
                  height: 50,
                  width: 50,
                  padding: EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: context.colors.lightCard,
                    shape: BoxShape.circle,
                  ),
                  child: SvgPicture.asset(
                    "assets/svgs/icons/sparkles.svg",
                    width: 20,
                    height: 20,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'Ask AI',
                  style: AppType.subhead(context.colors.textPrimary),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.symmetric(vertical: 14),
              child: VerticalDivider(
                color: context.colors.textPrimary.withValues(alpha: 0.3),
                thickness: 1,
                width: 1,
              ),
            ),
            Column(
              mainAxisSize: .min,
              children: [
                Container(
                  height: 50,
                  width: 50,
                  padding: EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: context.colors.lightCard,
                    shape: BoxShape.circle,
                  ),
                  child: SvgPicture.asset(
                    "assets/svgs/icons/recap.svg",
                    width: 10,
                    height: 10,
                  ),
                ),
                SizedBox(height: 10),
                Text(
                  'Recap',
                  style: AppType.subhead(context.colors.textPrimary),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
