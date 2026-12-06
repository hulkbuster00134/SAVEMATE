import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';

/// Prominent top card displaying the current main balance and a large Set Balance action.
class MainBalanceCard extends StatelessWidget {
  const MainBalanceCard({
    super.key,
    required this.balancePaise,
    required this.onSetBalancePressed,
  });

  final int balancePaise;
  final VoidCallback onSetBalancePressed;

  @override
  Widget build(BuildContext context) {
    final formattedBalance = formatPaise(balancePaise);

    return Semantics(
      container: true,
      label: 'Main Balance $formattedBalance',
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: AppColors.mainBalanceBackground,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Main Balance',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: AppColors.mainBalanceSubtext,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  formattedBalance,
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: AppTheme.mainAmountFontSize,
                    fontWeight: FontWeight.w800,
                    color: AppColors.mainBalanceText,
                    fontFeatures: [FontFeature.tabularFigures()],
                    height: 1.1,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: onSetBalancePressed,
                icon: const Icon(Icons.edit_rounded, size: 24),
                label: const Text('Set Balance'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.mainBalanceButtonBg,
                  foregroundColor: AppColors.mainBalanceButtonFg,
                  minimumSize: const Size(double.infinity, 56),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                  textStyle: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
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
