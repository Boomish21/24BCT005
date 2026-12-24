import 'package:flutter/foundation.dart';

import 'booking.dart';

/// Aggregated numbers shown on the dashboard, derived from the bookings list.
@immutable
class DashboardSummary {
  const DashboardSummary({
    required this.totalBookings,
    required this.totalAdvancesReceived,
    required this.totalOutstandingBalance,
    required this.upcomingEvents,
  });

  /// Builds the summary for [bookings].
  ///
  /// An event counts as upcoming when its calendar date is on or after
  /// [today] (defaults to now). Upcoming events are sorted soonest first.
  factory DashboardSummary.fromBookings(
    Iterable<Booking> bookings, {
    DateTime? today,
  }) {
    final referenceDay = _dateOnly(today ?? DateTime.now());
    final allBookings = bookings.toList(growable: false);
    var advancesReceived = 0;
    var outstandingBalance = 0;
    final upcoming = <Booking>[];

    for (final booking in allBookings) {
      advancesReceived += booking.advanceAmount;
      outstandingBalance += booking.outstandingAmount;
      if (!_dateOnly(booking.eventDate).isBefore(referenceDay)) {
        upcoming.add(booking);
      }
    }

    upcoming.sort((a, b) => a.eventDate.compareTo(b.eventDate));

    return DashboardSummary(
      totalBookings: allBookings.length,
      totalAdvancesReceived: advancesReceived,
      totalOutstandingBalance: outstandingBalance,
      upcomingEvents: List.unmodifiable(upcoming),
    );
  }

  static const DashboardSummary empty = DashboardSummary(
    totalBookings: 0,
    totalAdvancesReceived: 0,
    totalOutstandingBalance: 0,
    upcomingEvents: [],
  );

  final int totalBookings;
  final int totalAdvancesReceived;
  final int totalOutstandingBalance;
  final List<Booking> upcomingEvents;

  bool get hasBookings => totalBookings > 0;
  bool get hasOutstandingBalance => totalOutstandingBalance > 0;
  bool get hasUpcomingEvents => upcomingEvents.isNotEmpty;

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);
}
