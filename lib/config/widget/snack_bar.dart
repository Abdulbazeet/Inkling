import 'package:inkling/common/app_theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

class SnackBarWidget extends ConsumerStatefulWidget {
  final String text;
  final Color backgroundColor;
  final VoidCallback onDismissed;
  const SnackBarWidget({
    super.key,
    required this.text,
    required this.backgroundColor,
    required this.onDismissed,
  });

  @override
  ConsumerState<ConsumerStatefulWidget> createState() => _SnackBarWidgetState();
}

class _SnackBarWidgetState extends ConsumerState<SnackBarWidget>
    with TickerProviderStateMixin {
  late final AnimationController _animationController;
  late final Animation<Offset> _dropAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _dropAnimation =
        Tween<Offset>(begin: const Offset(0, -1.5), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutBack,
          ),
        );

    _animationController.forward();

    Future.delayed(const Duration(seconds: 2), () async {
      if (mounted) {
        await _animationController.reverse();

        if (mounted) {
          widget.onDismissed();

          // Tell the parent to remove the widget.
        }
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Positioned(
      top: 20,
      left: 30,
      right: 30,
      child: SlideTransition(
        position: _dropAnimation,
        child: Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: widget.backgroundColor,
            borderRadius: BorderRadius.circular(10),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          alignment: Alignment.center,
          child: Text(
            widget.text,
            textAlign: .center,
            style: context.text.bodyMedium?.copyWith(
              color: context.colors.bg,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );
  }
}
