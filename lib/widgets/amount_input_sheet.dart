import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';
import '../utils/currency_formatter.dart';

/// Transaction mode for [AmountInputSheet].
enum MoneyActionType {
  credit,
  spend,
}

/// Callback invoked when the user confirms a credit or spend transaction.
///
/// Receives [amountPaise] and a unique [requestId] for duplicate prevention.
typedef ConfirmMoneyCallback =
    Future<bool> Function(int amountPaise, String requestId);

/// Senior-friendly, no-typing modal bottom sheet for choosing and confirming
/// a credit or spend amount in integer paise.
class AmountInputSheet extends StatefulWidget {
  const AmountInputSheet({
    super.key,
    required this.actionType,
    required this.currentBalancePaise,
    required this.onConfirm,
  });

  final MoneyActionType actionType;
  final int currentBalancePaise;
  final ConfirmMoneyCallback onConfirm;

  /// Presents this sheet and returns the confirmed amount in paise, or `null`
  /// if cancelled or dismissed.
  static Future<int?> show(
    BuildContext context, {
    required MoneyActionType actionType,
    required int currentBalancePaise,
    required ConfirmMoneyCallback onConfirm,
  }) {
    return showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) => AmountInputSheet(
        actionType: actionType,
        currentBalancePaise: currentBalancePaise,
        onConfirm: onConfirm,
      ),
    );
  }

  @override
  State<AmountInputSheet> createState() => _AmountInputSheetState();
}

class _AmountInputSheetState extends State<AmountInputSheet> {
  static const List<int> _presetRupees = [
    10,
    20,
    50,
    100,
    200,
    500,
    1000,
    2000,
    5000,
  ];
  static const int _maxSliderRupees = 1000;
  static const int _sliderStepRupees = 10;
  static const int _maxCustomRupees = 9999999;

  int _amountPaise = 0;
  bool _showKeypad = false;
  bool _isConfirmStep = false;
  bool _isSubmitting = false;
  String? _pendingRequestId;

  bool get _isCredit => widget.actionType == MoneyActionType.credit;

  int get _amountRupees => _amountPaise ~/ 100;

  bool get _exceedsBalance =>
      !_isCredit && _amountPaise > widget.currentBalancePaise;

  bool get _canProceed => _amountPaise > 0 && !_exceedsBalance;

  int get _projectedBalancePaise => _isCredit
      ? widget.currentBalancePaise + _amountPaise
      : widget.currentBalancePaise - _amountPaise;

  void _setAmountRupees(int rupees) {
    final clamped = rupees.clamp(0, _maxCustomRupees);
    setState(() {
      _amountPaise = clamped * 100;
    });
  }

  void _onSliderChanged(double rawRupees) {
    final stepped = ((rawRupees / _sliderStepRupees).round() * _sliderStepRupees)
        .clamp(0, _maxSliderRupees);
    _setAmountRupees(stepped);
  }

  void _onDigitPressed(int digit) {
    final currentRupees = _amountRupees;
    final next = currentRupees == 0 ? digit : (currentRupees * 10) + digit;
    if (next <= _maxCustomRupees) {
      _setAmountRupees(next);
    }
  }

  void _onBackspacePressed() {
    _setAmountRupees(_amountRupees ~/ 10);
  }

  void _enterConfirmStep() {
    if (!_canProceed || _isSubmitting) {
      return;
    }
    setState(() {
      _pendingRequestId ??=
          'sheet_${DateTime.now().microsecondsSinceEpoch}_$_amountPaise';
      _isConfirmStep = true;
    });
  }

  Future<void> _handleConfirm() async {
    if (_isSubmitting || !_canProceed) {
      return;
    }
    final requestId = _pendingRequestId ??
        'sheet_${DateTime.now().microsecondsSinceEpoch}_$_amountPaise';
    setState(() {
      _isSubmitting = true;
    });

    bool succeeded;
    try {
      succeeded = await widget.onConfirm(_amountPaise, requestId);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context)
        ..clearSnackBars()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Could not save this transaction. Your balance was not changed.',
            ),
          ),
        );
      return;
    }
    if (!mounted) {
      return;
    }
    if (succeeded) {
      Navigator.of(context).pop(_amountPaise);
    } else {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final titleText = _isCredit ? 'Add Money' : 'Spend Money';
    final questionText = _isCredit
        ? 'How much money did you receive?'
        : 'How much money did you spend?';
    final titleColor = _isCredit ? AppColors.creditLabel : AppColors.spendLabel;
    final accentColor =
        _isCredit ? AppColors.creditButtonBg : AppColors.spendButtonBg;
    final lightTint =
        _isCredit ? AppColors.creditBackground : AppColors.spendBackground;
    final borderTint =
        _isCredit ? AppColors.creditBorder : AppColors.spendBorder;

    final maxSheetHeight = MediaQuery.sizeOf(context).height * 0.92;

    return ConstrainedBox(
      constraints: BoxConstraints(maxHeight: maxSheetHeight),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 48,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.divider,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                if (_isConfirmStep) ...[
                  IconButton(
                    onPressed: _isSubmitting
                        ? null
                        : () {
                            setState(() {
                              _isConfirmStep = false;
                            });
                          },
                    tooltip: 'Back',
                    icon: const Icon(Icons.arrow_back_rounded, size: 28),
                    style: IconButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      minimumSize: const Size(48, 48),
                    ),
                  ),
                  const SizedBox(width: 4),
                ],
                Expanded(
                  child: Text(
                    titleText,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w800,
                      color: titleColor,
                    ),
                  ),
                ),
                IconButton(
                  onPressed:
                      _isSubmitting ? null : () => Navigator.of(context).pop(),
                  tooltip: 'Close',
                  icon: const Icon(Icons.close_rounded, size: 28),
                  style: IconButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    minimumSize: const Size(48, 48),
                  ),
                ),
              ],
            ),
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(top: 4, bottom: 10),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!_isConfirmStep) ...[
                      _LiveAmountCard(
                        label: questionText,
                        amountPaise: _amountPaise,
                        titleColor: titleColor,
                        amountColor: _isCredit
                            ? AppColors.creditAmount
                            : AppColors.spendAmount,
                        backgroundColor: lightTint,
                        borderColor: borderTint,
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Expanded(
                            child: _ModeToggleButton(
                              label: 'Slider & Presets',
                              icon: Icons.tune_rounded,
                              isSelected: !_showKeypad,
                              accentColor: accentColor,
                              onPressed: () {
                                setState(() {
                                  _showKeypad = false;
                                });
                              },
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _ModeToggleButton(
                              label: 'Other Amount (Keypad)',
                              icon: Icons.dialpad_rounded,
                              isSelected: _showKeypad,
                              accentColor: accentColor,
                              onPressed: () {
                                setState(() {
                                  _showKeypad = true;
                                });
                              },
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      if (!_showKeypad) ...[
                        _AmountSliderSection(
                          amountRupees: _amountRupees,
                          accentColor: accentColor,
                          inactiveColor: lightTint,
                          onChanged: _onSliderChanged,
                        ),
                        const SizedBox(height: 10),
                        _PresetChipsGrid(
                          presetRupees: _presetRupees,
                          selectedRupees: _amountRupees,
                          accentColor: accentColor,
                          lightTint: lightTint,
                          borderTint: borderTint,
                          onSelected: _setAmountRupees,
                        ),
                      ] else ...[
                        _NumericKeypad(
                          onDigitPressed: _onDigitPressed,
                          onBackspacePressed: _onBackspacePressed,
                          onClearPressed: () => _setAmountRupees(0),
                        ),
                      ],
                    ] else ...[
                      const SizedBox(height: 8),
                      _ConfirmationStepCard(
                        isCredit: _isCredit,
                        amountPaise: _amountPaise,
                        projectedBalancePaise: _projectedBalancePaise,
                        backgroundColor: lightTint,
                        borderColor: borderTint,
                        accentColor: titleColor,
                      ),
                    ],
                    if (_exceedsBalance) ...[
                      const SizedBox(height: 14),
                      _OverspendWarningBanner(
                        availableBalancePaise: widget.currentBalancePaise,
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            if (!_isConfirmStep)
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _canProceed ? _enterConfirmStep : null,
                  style: FilledButton.styleFrom(
                    backgroundColor: accentColor,
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFD1D5DB),
                    disabledForegroundColor: const Color(0xFF4B5563),
                    minimumSize: const Size(double.infinity, 64),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  child: const Text('Continue'),
                ),
              )
            else
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _isSubmitting
                          ? null
                          : () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(
                          color: AppColors.textPrimary,
                          width: 2,
                        ),
                        minimumSize: const Size(0, 64),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        textStyle: const TextStyle(
                          fontSize: AppTheme.minLabelFontSize,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      child: const Text('CANCEL'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: (_canProceed && !_isSubmitting)
                          ? _handleConfirm
                          : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: accentColor,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: const Color(0xFFD1D5DB),
                        disabledForegroundColor: const Color(0xFF4B5563),
                        minimumSize: const Size(0, 64),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      child: const Text('CONFIRM'),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}

class _LiveAmountCard extends StatelessWidget {
  const _LiveAmountCard({
    required this.label,
    required this.amountPaise,
    required this.titleColor,
    required this.amountColor,
    required this.backgroundColor,
    required this.borderColor,
  });

  final String label;
  final int amountPaise;
  final Color titleColor;
  final Color amountColor;
  final Color backgroundColor;
  final Color borderColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: AppTheme.minLabelFontSize,
              fontWeight: FontWeight.w700,
              color: titleColor,
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            width: double.infinity,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                formatPaise(amountPaise),
                maxLines: 1,
                style: TextStyle(
                  fontSize: AppTheme.mainAmountFontSize,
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
    );
  }
}

class _ConfirmationStepCard extends StatelessWidget {
  const _ConfirmationStepCard({
    required this.isCredit,
    required this.amountPaise,
    required this.projectedBalancePaise,
    required this.backgroundColor,
    required this.borderColor,
    required this.accentColor,
  });

  final bool isCredit;
  final int amountPaise;
  final int projectedBalancePaise;
  final Color backgroundColor;
  final Color borderColor;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    final formattedAmount = formatPaise(amountPaise);
    final confirmationMessage = isCredit
        ? 'You are adding $formattedAmount to your balance.'
        : 'You are spending $formattedAmount.';

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: borderColor, width: 2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isCredit
                    ? Icons.add_circle_outline_rounded
                    : Icons.remove_circle_outline_rounded,
                size: 28,
                color: accentColor,
              ),
              const SizedBox(width: 10),
              Text(
                'Please Confirm',
                style: TextStyle(
                  fontSize: AppTheme.minLabelFontSize,
                  fontWeight: FontWeight.w800,
                  color: accentColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            confirmationMessage,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'New balance: ${formatPaise(projectedBalancePaise)}',
            style: const TextStyle(
              fontSize: AppTheme.minLabelFontSize,
              fontWeight: FontWeight.w700,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountSliderSection extends StatelessWidget {
  const _AmountSliderSection({
    required this.amountRupees,
    required this.accentColor,
    required this.inactiveColor,
    required this.onChanged,
  });

  final int amountRupees;
  final Color accentColor;
  final Color inactiveColor;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final sliderValue = amountRupees.clamp(0, 1000).toDouble();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 14,
            activeTrackColor: accentColor,
            inactiveTrackColor: inactiveColor,
            thumbColor: accentColor,
            overlayColor: accentColor.withAlpha(41),
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 18),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 28),
            tickMarkShape: SliderTickMarkShape.noTickMark,
          ),
          child: Slider(
            value: sliderValue,
            min: 0,
            max: 1000,
            divisions: 100,
            label: formatRupees(sliderValue.round()),
            onChanged: onChanged,
          ),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '₹0',
                style: TextStyle(
                  fontSize: AppTheme.minLabelFontSize,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                '₹1,000',
                style: TextStyle(
                  fontSize: AppTheme.minLabelFontSize,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _PresetChipsGrid extends StatelessWidget {
  const _PresetChipsGrid({
    required this.presetRupees,
    required this.selectedRupees,
    required this.accentColor,
    required this.lightTint,
    required this.borderTint,
    required this.onSelected,
  });

  final List<int> presetRupees;
  final int selectedRupees;
  final Color accentColor;
  final Color lightTint;
  final Color borderTint;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: presetRupees.map((preset) {
        final isSelected = selectedRupees == preset;
        return OutlinedButton(
          onPressed: () => onSelected(preset),
          style: OutlinedButton.styleFrom(
            backgroundColor: isSelected ? accentColor : lightTint,
            foregroundColor: isSelected ? Colors.white : AppColors.textPrimary,
            side: BorderSide(
              color: isSelected ? accentColor : borderTint,
              width: 2,
            ),
            minimumSize: const Size(84, 46),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: const TextStyle(
              fontSize: AppTheme.minLabelFontSize,
              fontWeight: FontWeight.w800,
            ),
          ),
          child: Text(formatRupees(preset)),
        );
      }).toList(),
    );
  }
}

class _ModeToggleButton extends StatelessWidget {
  const _ModeToggleButton({
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.accentColor,
    required this.onPressed,
  });

  final String label;
  final IconData icon;
  final bool isSelected;
  final Color accentColor;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      label: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(label, maxLines: 1),
      ),
      style: OutlinedButton.styleFrom(
        backgroundColor: isSelected ? accentColor : AppColors.background,
        foregroundColor: isSelected ? Colors.white : AppColors.textPrimary,
        side: BorderSide(
          color: isSelected ? accentColor : AppColors.divider,
          width: 2,
        ),
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: const TextStyle(
          fontSize: AppTheme.minLabelFontSize,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _NumericKeypad extends StatelessWidget {
  const _NumericKeypad({
    required this.onDigitPressed,
    required this.onBackspacePressed,
    required this.onClearPressed,
  });

  final ValueChanged<int> onDigitPressed;
  final VoidCallback onBackspacePressed;
  final VoidCallback onClearPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final row in const [
          [1, 2, 3],
          [4, 5, 6],
          [7, 8, 9],
        ]) ...[
          Row(
            children: [
              for (var i = 0; i < row.length; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _KeypadButton(
                    label: '${row[i]}',
                    onPressed: () => onDigitPressed(row[i]),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 8),
        ],
        Row(
          children: [
            Expanded(
              child: _KeypadButton(
                label: 'Clear',
                fontSize: 18,
                onPressed: onClearPressed,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _KeypadButton(
                label: '0',
                onPressed: () => onDigitPressed(0),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _KeypadButton(
                icon: Icons.backspace_outlined,
                semanticLabel: 'Backspace',
                onPressed: onBackspacePressed,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _KeypadButton extends StatelessWidget {
  const _KeypadButton({
    this.label,
    this.icon,
    this.semanticLabel,
    this.fontSize = 22,
    required this.onPressed,
  });

  final String? label;
  final IconData? icon;
  final String? semanticLabel;
  final double fontSize;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final child = icon != null
        ? Icon(icon, size: 24, semanticLabel: semanticLabel)
        : Text(label ?? '');

    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.textPrimary,
        side: const BorderSide(color: AppColors.divider, width: 1.5),
        minimumSize: const Size(0, 48),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        textStyle: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
        ),
      ),
      child: child,
    );
  }
}

class _OverspendWarningBanner extends StatelessWidget {
  const _OverspendWarningBanner({
    required this.availableBalancePaise,
  });

  final int availableBalancePaise;

  @override
  Widget build(BuildContext context) {
    final message = availableBalancePaise <= 0
        ? 'Your balance is ₹0. Add money or set your balance first.'
        : 'Cannot spend more than your balance (${formatPaise(availableBalancePaise)}).';

    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.savingsWarningBg,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppColors.savingsWarningBorder,
            width: 2,
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.warning_amber_rounded,
              size: 28,
              color: AppColors.savingsWarningIcon,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  fontSize: AppTheme.minLabelFontSize,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
