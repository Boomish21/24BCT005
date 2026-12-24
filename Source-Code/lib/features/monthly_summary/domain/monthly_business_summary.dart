import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../../dashboard/domain/booking.dart';

/// Booking count and total value for a single [EventCategory] in a month.
@immutable
class CategoryMonthlySummary {
  const CategoryMonthlySummary({
    required this.category,
    required this.bookingCount,
    required this.totalBookingValue,
  });

  final EventCategory category;
  final int bookingCount;
  final int totalBookingValue;
}

/// Business totals for bookings whose event date falls in one calendar month.
///
/// Bookings are grouped by the month of their event date. Money values are
/// whole rupees: the total booking value is the sum of every booking's agreed
/// price, the amount paid is everything collected so far (advances and
/// recorded payments), and the outstanding balance is the remaining amount.
@immutable
class MonthlyBusinessSummary {
  const MonthlyBusinessSummary({
    required this.month,
    required this.totalBookings,
    required this.totalBookingValue,
    required this.totalAmountPaid,
    required this.totalOutstandingBalance,
    this.categorySummaries = const [],
  });

  /// Summary for [month], ignoring any day or time-of-day component.
  factory MonthlyBusinessSummary.fromBookings(
    Iterable<Booking> bookings, {
    required DateTime month,
  }) {
    final normalizedMonth = _monthStart(month);
    return groupByMonth(bookings)[normalizedMonth] ??
        MonthlyBusinessSummary.empty(month: normalizedMonth);
  }

  /// Summary with zero bookings and zero money totals for [month].
  factory MonthlyBusinessSummary.empty({required DateTime month}) {
    return MonthlyBusinessSummary(
      month: _monthStart(month),
      totalBookings: 0,
      totalBookingValue: 0,
      totalAmountPaid: 0,
      totalOutstandingBalance: 0,
      categorySummaries: _emptyCategorySummaries(),
    );
  }

  /// Groups [bookings] by the calendar month of their event date.
  ///
  /// The returned map is keyed by the first day of each month and is sorted
  /// chronologically. Months without bookings are not included.
  static Map<DateTime, MonthlyBusinessSummary> groupByMonth(
    Iterable<Booking> bookings,
  ) {
    final runningTotals = <DateTime, _RunningTotals>{};
    for (final booking in bookings) {
      final month = _monthStart(booking.eventDate);
      runningTotals.putIfAbsent(month, _RunningTotals.new).add(booking);
    }

    final months = runningTotals.keys.toList()..sort();
    final grouped = <DateTime, MonthlyBusinessSummary>{};
    for (final month in months) {
      final totals = runningTotals[month]!;
      grouped[month] = MonthlyBusinessSummary(
        month: month,
        totalBookings: totals.totalBookings,
        totalBookingValue: totals.totalBookingValue,
        totalAmountPaid: totals.totalAmountPaid,
        totalOutstandingBalance: totals.totalOutstandingBalance,
        categorySummaries: totals.toCategorySummaries(),
      );
    }
    return UnmodifiableMapView(grouped);
  }

  /// Calendar month represented by this summary, normalized to its first day.
  final DateTime month;

  final int totalBookings;
  final int totalBookingValue;
  final int totalAmountPaid;
  final int totalOutstandingBalance;
  final List<CategoryMonthlySummary> categorySummaries;

  bool get hasBookings => totalBookings > 0;
  bool get hasOutstandingBalance => totalOutstandingBalance > 0;

  /// First day of the month before [month].
  DateTime get previousMonth => DateTime(month.year, month.month - 1);

  /// First day of the month after [month].
  DateTime get nextMonth => DateTime(month.year, month.month + 1);

  static DateTime _monthStart(DateTime value) =>
      DateTime(value.year, value.month);

  static List<CategoryMonthlySummary> _emptyCategorySummaries() =>
      List.unmodifiable([
        for (final category in EventCategory.values)
          CategoryMonthlySummary(
            category: category,
            bookingCount: 0,
            totalBookingValue: 0,
          ),
      ]);
}

class _RunningTotals {
  int totalBookings = 0;
  int totalBookingValue = 0;
  int totalAmountPaid = 0;
  int totalOutstandingBalance = 0;
  final Map<EventCategory, int> _categoryCounts = {};
  final Map<EventCategory, int> _categoryValues = {};

  void add(Booking booking) {
    totalBookings++;
    totalBookingValue += booking.totalAmount;
    totalAmountPaid += booking.advanceAmount;
    totalOutstandingBalance += booking.outstandingAmount;
    final category = booking.category;
    _categoryCounts[category] = (_categoryCounts[category] ?? 0) + 1;
    _categoryValues[category] =
        (_categoryValues[category] ?? 0) + booking.totalAmount;
  }

  List<CategoryMonthlySummary> toCategorySummaries() => List.unmodifiable([
    for (final category in EventCategory.values)
      CategoryMonthlySummary(
        category: category,
        bookingCount: _categoryCounts[category] ?? 0,
        totalBookingValue: _categoryValues[category] ?? 0,
      ),
  ]);
}
