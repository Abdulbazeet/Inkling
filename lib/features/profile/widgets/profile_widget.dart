import 'package:flutter/material.dart';
import 'package:inkling/common/app_theme.dart';

class ProfileWidget extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? child;
  final List<Widget> children;

  const ProfileWidget({
    super.key,
    required this.title,
     this.subtitle,
    this.child,
    this.children = const [],
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: context.colors.surface,
        border: Border.all(
          color: context.colors.textPrimary.withValues(alpha: .12),
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: context.text.bodyMedium?.copyWith(
                        color: context.colors.textPrimary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 3),
                    if(subtitle != null)
                    Text(
                      subtitle!,
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.textPrimary.withValues(alpha: .6),
                      ),
                    ),
                  ],
                ),
              ),
              if (child != null) ...[const SizedBox(width: 12), child!],
            ],
          ),
          for (final child in children) ...[
            Divider(
              color: context.colors.textPrimary.withValues(alpha: .12),
              thickness: 1,
              height: 28,
            ),
            child,
          ],
        ],
      ),
    );
  }
}
