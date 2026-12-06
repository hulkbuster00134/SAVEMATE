import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Card comparing today's net savings against yesterday in plain language.
class DailySavingsCard extends StatelessWidget {
  const DailySavingsCard({
    super.key,
    required this.summaryText,
    required this.breakdownText,
    required this.isAheadOrEqual,
  });

  final String summaryText;
  final String breakdownText;
  final bool isAheadOrEqual;

  @override
  Widget build(BuildContext context) {
    final bgColor = isAheadOrEqual
        ? AppColors.savingsPositiveBg
        : AppColors.savingsWarningBg;
    final borderColor = isAheadOrEqual
        ? AppColors.savingsPositiveBorder
        : AppColors.savingsWarningBorder;
    final accentColor = isAheadOrEqual
        ? AppColors.savingsPositiveIcon
        : AppColors.savingsWarningIcon;
    final icon = isAheadOrEqual
        ? Icons.trending_up_rounded
        : Icons.trending_down_rounded;

    return Semantics(
      container: true,
      label: 'Daily Savings. $summaryText. $breakdownText',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 26, color: accentColor),
                const SizedBox(width: 10),
                Text(
                  'Daily Savings',
                  style: TextStyle(
                    fontSize: AppTheme.minLabelFontSize,
                    fontWeight: FontWeight.w700,
                    color: accentColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              summaryText,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              breakdownText,
              style: const TextStyle(
                fontSize: AppTheme.minLabelFontSize,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
