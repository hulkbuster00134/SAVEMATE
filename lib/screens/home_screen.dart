import 'package:material_ui/material_ui.dart';

import '../state/balance_state.dart';
import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';
import '../widgets/amount_input_sheet.dart';
import '../widgets/daily_savings_card.dart';
import '../widgets/daily_summary_row.dart';
import '../widgets/main_balance_card.dart';
import '../widgets/recent_activity_section.dart';
import '../widgets/set_balance_dialog.dart';

/// Primary home screen with large, high-contrast cards, recent activity,
/// and bottom transaction buttons.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.state,
  });

  final BalanceState state;

  Future<void> _openSetBalanceDialog(BuildContext context) async {
    final newOpeningPaise = await showDialog<int>(
      context: context,
      builder: (context) => SetBalanceDialog(
        currentOpeningBalancePaise: state.openingBalancePaise,
      ),
    );
    if (newOpeningPaise != null) {
      try {
        await state.setOpeningBalancePaise(newOpeningPaise);
      } catch (_) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context)
          ..clearSnackBars()
          ..showSnackBar(
            const SnackBar(
              content: Text(
                'Could not save your opening balance. Your balance was not changed.',
              ),
            ),
          );
      }
    }
  }

  Future<void> _openAmountSheet(
    BuildContext context,
    MoneyActionType actionType,
  ) async {
    final confirmedPaise = await AmountInputSheet.show(
      context,
      actionType: actionType,
      currentBalancePaise: state.mainBalancePaise,
      onConfirm: (amountPaise, requestId) {
        if (actionType == MoneyActionType.credit) {
          return state.creditMoneyPaise(amountPaise, requestId: requestId);
        }
        return state.spendMoneyPaise(amountPaise, requestId: requestId);
      },
    );

    if (!context.mounted || confirmedPaise == null) {
      return;
    }

    final formatted = formatPaise(confirmedPaise);
    final feedbackText = actionType == MoneyActionType.credit
        ? 'Added $formatted to your balance.'
        : 'Spent $formatted from your balance.';

    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 3),
        content: Text(feedbackText),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Padding(
          padding: EdgeInsets.only(left: 4),
          child: Text('My Money'),
        ),
      ),
      body: SafeArea(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) {
            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        MainBalanceCard(
                          balancePaise: state.mainBalancePaise,
                          onSetBalancePressed: () =>
                              _openSetBalanceDialog(context),
                        ),
                        const SizedBox(height: 18),
                        DailySummaryRow(
                          creditedTodayPaise: state.creditedTodayPaise,
                          spentTodayPaise: state.spentTodayPaise,
                        ),
                        const SizedBox(height: 18),
                        DailySavingsCard(
                          summaryText: state.dailySavingsSummary,
                          breakdownText: state.dailyNetBreakdownText,
                          isAheadOrEqual: state.isSavingsAheadOrEqual,
                        ),
                        const SizedBox(height: 22),
                        RecentActivitySection(
                          transactions: state.recentTransactions,
                        ),
                      ],
                    ),
                  ),
                ),
                _BottomActionBar(
                  onCreditPressed: () =>
                      _openAmountSheet(context, MoneyActionType.credit),
                  onSpendPressed: () =>
                      _openAmountSheet(context, MoneyActionType.spend),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BottomActionBar extends StatelessWidget {
  const _BottomActionBar({
    required this.onCreditPressed,
    required this.onSpendPressed,
  });

  final VoidCallback onCreditPressed;
  final VoidCallback onSpendPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(
          top: BorderSide(color: AppColors.divider, width: 1.5),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ActionButton(
            label: '+ Credit Money',
            backgroundColor: AppColors.creditButtonBg,
            foregroundColor: AppColors.creditButtonFg,
            onPressed: onCreditPressed,
          ),
          const SizedBox(height: 12),
          _ActionButton(
            label: '- Spend Money',
            backgroundColor: AppColors.spendButtonBg,
            foregroundColor: AppColors.spendButtonFg,
            onPressed: onSpendPressed,
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.onPressed,
  });

  final String label;
  final Color backgroundColor;
  final Color foregroundColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: FilledButton(
        onPressed: onPressed,
        style: FilledButton.styleFrom(
          backgroundColor: backgroundColor,
          foregroundColor: foregroundColor,
          minimumSize: const Size(double.infinity, 64),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
          ),
        ),
        child: Text(label),
      ),
    );
  }
}
