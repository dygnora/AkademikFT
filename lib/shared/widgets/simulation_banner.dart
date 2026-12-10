import 'package:flutter/material.dart';

import '../../core/constants/app_constants.dart';
import '../../core/theme/app_theme.dart';

/// Explicit banner indicating the active Fuzzy Tsukamoto parameters are in
/// simulation/draft mode and have not yet been scientifically validated.
class SimulationBanner extends StatelessWidget {
  const SimulationBanner({
    super.key,
    required this.configVersion,
    this.compact = false,
  });

  final String configVersion;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bgColor = isDark
        ? AppTheme.secondaryColor.withValues(alpha: 0.16)
        : const Color(0xFFFFFBEB);
    final borderColor = AppTheme.secondaryColor.withValues(alpha: 0.40);
    final textColor =
        isDark ? const Color(0xFFFCD34D) : const Color(0xFF92400E);

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: compact ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.science_outlined, size: 18, color: textColor),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              '${AppConstants.simulationBannerText} ($configVersion)',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: textColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
