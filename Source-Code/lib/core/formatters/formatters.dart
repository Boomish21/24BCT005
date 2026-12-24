import 'package:intl/intl.dart';

final NumberFormat _money = NumberFormat.currency(
  locale: 'en_IN',
  symbol: '₹',
  decimalDigits: 0,
);
final DateFormat _eventDate = DateFormat('EEE, d MMM yyyy');
final DateFormat _monthLabel = DateFormat('MMM');
final DateFormat _monthYear = DateFormat('MMMM yyyy');

/// Formats a whole-rupee amount with Indian digit grouping, e.g. `₹2,50,000`.
String formatMoney(int amount) => _money.format(amount);

/// Formats an event date for display, e.g. `Sat, 12 Jan 2027`.
String formatEventDate(DateTime date) => _eventDate.format(date);

/// Formats the month abbreviation shown on an event date tile, e.g. `JAN`.
String formatMonthLabel(DateTime date) =>
    _monthLabel.format(date).toUpperCase();

/// Formats a calendar month heading, e.g. `January 2027`.
String formatMonthYear(DateTime date) => _monthYear.format(date);

/// Whole calendar days from [from] (defaults to now) until [date].
///
/// Uses UTC calendar dates so daylight-saving shifts never cause an off-by-one
/// day. Negative values mean the date is in the past.
int daysUntil(DateTime date, {DateTime? from}) {
  final start = from ?? DateTime.now();
  final startDay = DateTime.utc(start.year, start.month, start.day);
  final targetDay = DateTime.utc(date.year, date.month, date.day);
  return targetDay.difference(startDay).inDays;
}

/// Human-friendly countdown for an upcoming event, e.g. `Today`, `In 5 days`.
String formatCountdown(int days) {
  if (days <= 0) return 'Today';
  if (days == 1) return 'Tomorrow';
  return 'In $days days';
}
