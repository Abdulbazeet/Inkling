import 'package:flutter/material.dart';
import 'package:inkling/common/app_theme.dart';

class ProfileWidget extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? value;
  final List<Widget> children;

  const ProfileWidget({
    super.key,
    required this.title,
    required this.subtitle,
    this.value,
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
                    Text(
                      subtitle,
                      style: context.text.bodySmall?.copyWith(
                        color: context.colors.textPrimary.withValues(alpha: .6),
                      ),
                    ),
                  ],
                ),
              ),
              if (value != null) ...[
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: context.colors.accent.withValues(alpha: .15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    value!,
                    style: context.text.bodyMedium?.copyWith(
                      color: context.colors.accent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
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
