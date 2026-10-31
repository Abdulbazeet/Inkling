import 'package:inkling/common/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class OnboardWidget extends ConsumerStatefulWidget {
  const OnboardWidget({super.key});
  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _OnboardWidgetState();
}

class _OnboardWidgetState extends ConsumerState<OnboardWidget> {
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Row(
          mainAxisSize: .max,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(width: 10),
            Transform.rotate(
              angle: -.2,
              child: Container(
                height: 180,
                width: 110,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20),
                  gradient: LinearGradient(
                    colors: [
                      context.colors.accent.withValues(alpha: .5),
                      context.colors.accent,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  image: const DecorationImage(
                    fit: .fill,
                    image: AssetImage("assets/Crimeandpunishmentcover.png"),
                  ),
                ),
              ),
            ),

            Transform.translate(
              offset: Offset(-10, -20),
              child: Container(
                height: 180,
                width: 110,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  gradient: LinearGradient(
                    colors: [
                      context.colors.accent.withValues(alpha: .5),
                      context.colors.accent,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  image: const DecorationImage(
                    fit: .fill,
                    image: AssetImage("assets/4934.jpg"),
                  ),
                ),
              ),
            ),

            Transform.translate(
              offset: Offset(-20, 0),
              child: Transform.rotate(
                angle: .2,
                child: Container(
                  height: 180,
                  width: 110,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: LinearGradient(
                      colors: [
                        context.colors.accent.withValues(alpha: .5),
                        context.colors.accent,
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    image: const DecorationImage(
                      fit: .fill,
                      image: AssetImage(
                        "assets/Dracula-First-Edition-1897.jpg",
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
