import 'package:flutter_test/flutter_test.dart';
import 'package:notifyloop/core/formatters/formatters.dart';

void main() {
  group('formatMoney', () {
    test('formats whole rupees with Indian digit grouping', () {
      expect(formatMoney(0), '₹0');
      expect(formatMoney(250000), '₹2,50,000');
      expect(formatMoney(15000000), '₹1,50,00,000');
    });
  });

  group('daysUntil', () {
    test('counts calendar days and ignores the time of day', () {
      final from = DateTime(2026, 12, 24, 23, 50);

      expect(daysUntil(DateTime(2026, 12, 24, 0, 5), from: from), 0);
      expect(daysUntil(DateTime(2026, 12, 25, 0, 1), from: from), 1);
      expect(daysUntil(DateTime(2026, 12, 29), from: from), 5);
      expect(daysUntil(DateTime(2026, 12, 20), from: from), -4);
    });
  });

  group('formatCountdown', () {
    test('returns friendly labels for the days ahead', () {
      expect(formatCountdown(0), 'Today');
      expect(formatCountdown(1), 'Tomorrow');
      expect(formatCountdown(5), 'In 5 days');
    });
  });

  test('formats event dates and month labels', () {
    final date = DateTime(2026, 12, 24);

    expect(formatEventDate(date), 'Thu, 24 Dec 2026');
    expect(formatMonthLabel(date), 'DEC');
    expect(formatMonthYear(date), 'December 2026');
  });
}
