const List<String> _monthAbbreviations = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// Formats a transaction timestamp as a short, readable date and 12-hour time
/// (e.g., `5 Dec, 9:14 PM`).
String formatTransactionDateTime(DateTime timestamp) {
  final day = timestamp.day;
  final month = _monthAbbreviations[timestamp.month - 1];
  final hour24 = timestamp.hour;
  final period = hour24 >= 12 ? 'PM' : 'AM';
  final hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12;
  final minute = timestamp.minute.toString().padLeft(2, '0');

  return '$day $month, $hour12:$minute $period';
}
