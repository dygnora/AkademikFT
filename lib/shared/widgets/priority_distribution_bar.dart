import 'package:flutter/material.dart';

/// Proportional horizontal segmented bar showing High / Medium / Low mentoring priority distribution.
class PriorityDistributionBar extends StatelessWidget {
  const PriorityDistributionBar({
    super.key,
    required this.highCount,
    required this.mediumCount,
    required this.lowCount,
  });

  final int highCount;
  final int mediumCount;
  final int lowCount;

  @override
  Widget build(BuildContext context) {
    final total = highCount + mediumCount + lowCount;
    final theme = Theme.of(context);

    if (total == 0) {
      return const SizedBox.shrink();
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 4,
              children: [
                Text(
                  'Distribusi Prioritas ($total Mahasiswa Siap Hitung)',
                  style: theme.textTheme.bodySmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Tinggi • Sedang • Rendah',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 12,
                child: Row(
                  children: [
                    if (highCount > 0)
                      Flexible(
                        flex: highCount,
                        child: Container(color: const Color(0xFFDC2626)),
                      ),
                    if (mediumCount > 0)
                      Flexible(
                        flex: mediumCount,
                        child: Container(color: const Color(0xFFD97706)),
                      ),
                    if (lowCount > 0)
                      Flexible(
                        flex: lowCount,
                        child: Container(color: const Color(0xFF15803D)),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                _LegendItem(
                  color: const Color(0xFFDC2626),
                  label: 'Tinggi: $highCount',
                ),
                _LegendItem(
                  color: const Color(0xFFD97706),
                  label: 'Sedang: $mediumCount',
                ),
                _LegendItem(
                  color: const Color(0xFF15803D),
                  label: 'Rendah: $lowCount',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(3),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}
