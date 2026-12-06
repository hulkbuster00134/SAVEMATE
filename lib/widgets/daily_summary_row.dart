import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';

/// Side-by-side cards showing today's credited (green) and spent (red/amber) totals.
class DailySummaryRow extends StatelessWidget {
  const DailySummaryRow({
    super.key,
    required this.creditedTodayPaise,
    required this.spentTodayPaise,
  });

  final int creditedTodayPaise;
  final int spentTodayPaise;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: _SummaryMetricCard(
              title: 'Credited Today',
              amountPaise: creditedTodayPaise,
              icon: Icons.arrow_downward_rounded,
              backgroundColor: AppColors.creditBackground,
              borderColor: AppColors.creditBorder,
              labelColor: AppColors.creditLabel,
              amountColor: AppColors.creditAmount,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: _SummaryMetricCard(
              title: 'Spent Today',
              amountPaise: spentTodayPaise,
              icon: Icons.arrow_upward_rounded,
              backgroundColor: AppColors.spendBackground,
              borderColor: AppColors.spendBorder,
              labelColor: AppColors.spendLabel,
              amountColor: AppColors.spendAmount,
            ),
          ),
        ],
      ),
    );
  }
}

class _SummaryMetricCard extends StatelessWidget {
  const _SummaryMetricCard({
    required this.title,
    required this.amountPaise,
    required this.icon,
    required this.backgroundColor,
    required this.borderColor,
    required this.labelColor,
    required this.amountColor,
  });

  final String title;
  final int amountPaise;
  final IconData icon;
  final Color backgroundColor;
  final Color borderColor;
  final Color labelColor;
  final Color amountColor;

  @override
  Widget build(BuildContext context) {
    final formattedAmount = formatPaise(amountPaise);

    return Semantics(
      container: true,
      label: '$title $formattedAmount',
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: backgroundColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: borderColor, width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: labelColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: AppTheme.minLabelFontSize,
                      fontWeight: FontWeight.w700,
                      color: labelColor,
                      height: 1.2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formattedAmount,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: AppTheme.cardAmountFontSize,
                    fontWeight: FontWeight.w800,
                    color: amountColor,
                    fontFeatures: const [FontFeature.tabularFigures()],
                    height: 1.1,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
