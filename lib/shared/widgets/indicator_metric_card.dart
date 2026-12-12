import 'package:flutter/material.dart';

import 'status_badge.dart';

/// Clean academic indicator row/card with clear scale context and status badge.
class IndicatorMetricCard extends StatelessWidget {
  const IndicatorMetricCard({
    super.key,
    required this.icon,
    required this.title,
    required this.valueText,
    required this.contextText,
    required this.progress,
    required this.statusLabel,
    required this.statusColor,
  });

  final IconData icon;
  final String title;
  final String valueText;
  final String contextText;
  final double? progress;
  final String statusLabel;
  final Color statusColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 18, color: theme.colorScheme.primary),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            StatusBadge(label: statusLabel, color: statusColor),
            const SizedBox(width: 8),
            Text(
              valueText,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        if (progress != null) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress!.clamp(0.0, 1.0),
              minHeight: 6,
              backgroundColor: theme.colorScheme.surfaceContainerHighest
                  .withValues(alpha: 0.5),
              color: statusColor,
            ),
          ),
        ],
        const SizedBox(height: 5),
        Text(
          contextText,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
