/// Formats an integer paise amount using Indian numbering (e.g., ₹1,25,000).
///
/// Whole-rupee amounts omit `.00` for clean, high-contrast readability, while
/// fractional paise values display two decimal places (e.g., ₹500.50).
String formatPaise(int amountPaise) {
  final isNegative = amountPaise < 0;
  final absPaise = amountPaise.abs();
  final wholeRupees = absPaise ~/ 100;
  final remainderPaise = absPaise % 100;

  final formattedWhole = _formatIndianDigits(wholeRupees.toString());
  final sign = isNegative ? '-' : '';

  if (remainderPaise == 0) {
    return '$sign₹$formattedWhole';
  }

  final paiseSuffix = remainderPaise.toString().padLeft(2, '0');
  return '$sign₹$formattedWhole.$paiseSuffix';
}

/// Formats an integer rupee amount using Indian numbering (e.g., ₹1,25,000).
String formatRupees(int amountRupees) => formatPaise(amountRupees * 100);

String _formatIndianDigits(String digits) {
  if (digits.length <= 3) {
    return digits;
  }

  final lastThree = digits.substring(digits.length - 3);
  final remaining = digits.substring(0, digits.length - 3);

  final buffer = StringBuffer();
  for (var i = 0; i < remaining.length; i++) {
    if (i > 0 && (remaining.length - i) % 2 == 0) {
      buffer.write(',');
    }
    buffer.write(remaining[i]);
  }

  return '${buffer.toString()},$lastThree';
}
