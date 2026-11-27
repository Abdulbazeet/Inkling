import 'dart:math' as math;

import 'package:flutter/material.dart';

class TypingDots extends StatefulWidget {
  const TypingDots({super.key, required this.color});
  final Color color;

  @override
  State<TypingDots> createState() => _TypingDotsState();
}

class _TypingDotsState extends State<TypingDots>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1200),
  )..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  // 0 -> 1 -> 0 for the first half of the cycle, then rests. Each dot starts a bit later.
  double _wave(int i) {
    final t = (_c.value - i * 0.18) % 1.0;
    return t < 0.5 ? math.sin(t * 2 * math.pi) : 0.0;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Transform.translate(
              offset: Offset(0, -4 * _wave(i)),
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 2.5),
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: widget.color.withValues(alpha: 0.35 + 0.65 * _wave(i)),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
