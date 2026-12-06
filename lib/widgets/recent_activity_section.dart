import 'package:material_ui/material_ui.dart';

import '../models/transaction.dart';
import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../utils/date_time_formatter.dart';

/// Dashboard section displaying confirmed transactions newest first.
class RecentActivitySection extends StatelessWidget {
  const RecentActivitySection({
    super.key,
    required this.transactions,
  });

  /// Confirmed transactions already ordered newest first.
  final List<Transaction> transactions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Recent Activity',
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        if (transactions.isEmpty)
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.divider, width: 1.5),
            ),
            child: const Text(
              'No transactions yet.',
              style: TextStyle(
                fontSize: AppTheme.minLabelFontSize,
                fontWeight: FontWeight.w600,
                color: AppColors.textSecondary,
              ),
            ),
          )
        else
          Column(
            children: [
              for (var i = 0; i < transactions.length; i++) ...[
                if (i > 0) const SizedBox(height: 10),
                _TransactionTile(transaction: transactions[i]),
              ],
            ],
          ),
      ],
    );
  }
}

class _TransactionTile extends StatelessWidget {
  const _TransactionTile({
    required this.transaction,
  });

  final Transaction transaction;

  @override
  Widget build(BuildContext context) {
    final isCredit = transaction.type == TransactionType.credit;
    final badgeBg =
        isCredit ? AppColors.creditBackground : AppColors.spendBackground;
    final badgeBorder =
        isCredit ? AppColors.creditBorder : AppColors.spendBorder;
    final accentColor = isCredit ? AppColors.creditLabel : AppColors.spendLabel;
    final amountColor =
        isCredit ? AppColors.creditAmount : AppColors.spendAmount;
    final typeLabel = isCredit ? 'Credited' : 'Spent';
    final prefix = isCredit ? '+' : '-';
    final formattedAmount = '$prefix${formatPaise(transaction.amountPaise)}';
    final formattedDate = formatTransactionDateTime(transaction.timestamp);

    return Semantics(
      container: true,
      label: '$typeLabel $formattedAmount on $formattedDate',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppColors.divider, width: 1.5),
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: badgeBg,
                shape: BoxShape.circle,
                border: Border.all(color: badgeBorder, width: 2),
              ),
              child: Icon(
                isCredit
                    ? Icons.arrow_downward_rounded
                    : Icons.arrow_upward_rounded,
                size: 24,
                color: accentColor,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    typeLabel,
                    style: TextStyle(
                      fontSize: AppTheme.minLabelFontSize,
                      fontWeight: FontWeight.w800,
                      color: accentColor,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      fontSize: AppTheme.minLabelFontSize,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Text(
              formattedAmount,
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                color: amountColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
