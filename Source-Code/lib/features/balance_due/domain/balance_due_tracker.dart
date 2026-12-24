import 'package:flutter/foundation.dart';

import '../../../core/formatters/formatters.dart';
import '../../dashboard/domain/booking.dart';

/// Time buckets used by the balance due tracker.
enum BalanceDueBucket {
  /// The balance due date has already passed.
  overdue,

  /// The balance is due on the reference day.
  dueToday,

  /// The balance is due within the next [BalanceDueTracker.dueSoonWindowDays]
  /// days.
  dueSoon,
}

/// One section of the balance due tracker, with its bookings and total.
@immutable
class BalanceDueGroup {
  const BalanceDueGroup({required this.bucket, required this.bookings});

  final BalanceDueBucket bucket;
  final List<Booking> bookings;

  bool get isEmpty => bookings.isEmpty;

  int get totalOutstanding => bookings.fold<int>(
    0,
    (total, booking) => total + booking.outstandingAmount,
  );
}

/// Outstanding balances grouped by how soon they are due.
///
/// Paid bookings and bookings whose balance is due more than
/// [dueSoonWindowDays] days after [referenceDate] are left out. Bookings in
/// each bucket are ordered by due date, then event name and id.
@immutable
class BalanceDueTracker {
  const BalanceDueTracker({
    required this.overdue,
    required this.dueToday,
    required this.dueSoon,
    required this.referenceDate,
  });

  /// Builds the tracker from [bookings] relative to [today] (defaults to now).
  factory BalanceDueTracker.fromBookings(
    Iterable<Booking> bookings, {
    DateTime? today,
  }) {
    final reference = today ?? DateTime.now();
    final overdue = <Booking>[];
    final dueToday = <Booking>[];
    final dueSoon = <Booking>[];

    for (final booking in bookings) {
      if (booking.outstandingAmount <= 0) continue;
      final days = daysUntil(booking.balanceDueDate, from: reference);
      if (days < 0) {
        overdue.add(booking);
      } else if (days == 0) {
        dueToday.add(booking);
      } else if (days <= dueSoonWindowDays) {
        dueSoon.add(booking);
      }
    }

    overdue.sort(_compareDueDates);
    dueToday.sort(_compareDueDates);
    dueSoon.sort(_compareDueDates);

    return BalanceDueTracker(
      overdue: List.unmodifiable(overdue),
      dueToday: List.unmodifiable(dueToday),
      dueSoon: List.unmodifiable(dueSoon),
      referenceDate: reference,
    );
  }

  /// Number of days ahead that still counts as "Due Soon".
  static const int dueSoonWindowDays = 7;

  final List<Booking> overdue;
  final List<Booking> dueToday;
  final List<Booking> dueSoon;

  /// Date used to decide which bucket each booking belongs to.
  final DateTime referenceDate;

  /// All three sections, in display order.
  List<BalanceDueGroup> get groups => [
    BalanceDueGroup(bucket: BalanceDueBucket.overdue, bookings: overdue),
    BalanceDueGroup(bucket: BalanceDueBucket.dueToday, bookings: dueToday),
    BalanceDueGroup(bucket: BalanceDueBucket.dueSoon, bookings: dueSoon),
  ];

  int get totalCount => overdue.length + dueToday.length + dueSoon.length;

  bool get isEmpty => totalCount == 0;

  int get totalOutstanding =>
      overdue.fold<int>(
        0,
        (total, booking) => total + booking.outstandingAmount,
      ) +
      dueToday.fold<int>(
        0,
        (total, booking) => total + booking.outstandingAmount,
      ) +
      dueSoon.fold<int>(
        0,
        (total, booking) => total + booking.outstandingAmount,
      );

  /// Whole calendar days from [referenceDate] until [booking]'s due date.
  ///
  /// Negative values mean the balance is overdue.
  int daysUntilDue(Booking booking) =>
      daysUntil(booking.balanceDueDate, from: referenceDate);
}

int _compareDueDates(Booking a, Booking b) {
  final dateA = _dayOnly(a.balanceDueDate);
  final dateB = _dayOnly(b.balanceDueDate);
  final byDate = dateA.compareTo(dateB);
  if (byDate != 0) return byDate;
  final byTitle = a.eventTitle.toLowerCase().compareTo(
    b.eventTitle.toLowerCase(),
  );
  if (byTitle != 0) return byTitle;
  return a.id.compareTo(b.id);
}

DateTime _dayOnly(DateTime date) =>
    DateTime.utc(date.year, date.month, date.day);
