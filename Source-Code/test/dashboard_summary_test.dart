import 'package:flutter_test/flutter_test.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';
import 'package:notifyloop/features/dashboard/domain/dashboard_summary.dart';

Booking _booking({
  required String id,
  required DateTime eventDate,
  required int total,
  required int advance,
}) {
  return Booking(
    id: id,
    eventTitle: 'Event $id',
    customerName: 'Customer $id',
    eventDate: eventDate,
    totalAmount: total,
    advanceAmount: advance,
  );
}

void main() {
  final today = DateTime(2026, 12, 24, 15, 30);

  group('DashboardSummary.fromBookings', () {
    test('returns zeros and no events for an empty list', () {
      final summary = DashboardSummary.fromBookings(const [], today: today);

      expect(summary.totalBookings, 0);
      expect(summary.totalAdvancesReceived, 0);
      expect(summary.totalOutstandingBalance, 0);
      expect(summary.upcomingEvents, isEmpty);
      expect(summary.hasBookings, isFalse);
      expect(summary.hasUpcomingEvents, isFalse);
      expect(summary.hasOutstandingBalance, isFalse);
    });

    test('totals advances and outstanding across all bookings', () {
      final summary = DashboardSummary.fromBookings([
        _booking(
          id: '1',
          eventDate: DateTime(2027, 1, 5),
          total: 250000,
          advance: 75000,
        ),
        _booking(
          id: '2',
          eventDate: DateTime(2026, 12, 1),
          total: 150000,
          advance: 150000,
        ),
        _booking(
          id: '3',
          eventDate: DateTime(2027, 2, 10),
          total: 85000,
          advance: 30000,
        ),
      ], today: today);

      expect(summary.totalBookings, 3);
      expect(summary.totalAdvancesReceived, 255000);
      // 175,000 + 0 + 55,000 outstanding across the three bookings.
      expect(summary.totalOutstandingBalance, 230000);
      expect(summary.hasOutstandingBalance, isTrue);
    });

    test('includes today and future events, excludes past events', () {
      final summary = DashboardSummary.fromBookings([
        _booking(
          id: 'past',
          eventDate: DateTime(2026, 12, 23, 23, 59),
          total: 100000,
          advance: 100000,
        ),
        _booking(
          id: 'today',
          eventDate: DateTime(2026, 12, 24, 0, 1),
          total: 100000,
          advance: 50000,
        ),
        _booking(
          id: 'future',
          eventDate: DateTime(2027, 1, 3),
          total: 100000,
          advance: 0,
        ),
      ], today: today);

      expect(summary.totalBookings, 3);
      expect(summary.upcomingEvents.map((booking) => booking.id), [
        'today',
        'future',
      ]);
      expect(summary.hasUpcomingEvents, isTrue);
    });

    test('sorts upcoming events soonest first', () {
      final summary = DashboardSummary.fromBookings([
        _booking(
          id: 'later',
          eventDate: DateTime(2027, 3, 1),
          total: 100000,
          advance: 0,
        ),
        _booking(
          id: 'soon',
          eventDate: DateTime(2026, 12, 26),
          total: 100000,
          advance: 0,
        ),
        _booking(
          id: 'sooner',
          eventDate: DateTime(2026, 12, 25),
          total: 100000,
          advance: 0,
        ),
      ], today: today);

      expect(summary.upcomingEvents.map((booking) => booking.id), [
        'sooner',
        'soon',
        'later',
      ]);
    });

    test('reports no upcoming events when every booking is in the past', () {
      final summary = DashboardSummary.fromBookings([
        _booking(
          id: 'past',
          eventDate: DateTime(2026, 11, 1),
          total: 50000,
          advance: 50000,
        ),
      ], today: today);

      expect(summary.totalBookings, 1);
      expect(summary.upcomingEvents, isEmpty);
      expect(summary.hasUpcomingEvents, isFalse);
    });

    test('fully paid bookings add nothing to outstanding', () {
      final summary = DashboardSummary.fromBookings([
        _booking(
          id: 'paid',
          eventDate: DateTime(2027, 1, 1),
          total: 150000,
          advance: 150000,
        ),
      ], today: today);

      expect(summary.totalAdvancesReceived, 150000);
      expect(summary.totalOutstandingBalance, 0);
      expect(summary.hasOutstandingBalance, isFalse);
    });

    test('empty constant is a blank summary', () {
      expect(DashboardSummary.empty.hasBookings, isFalse);
      expect(DashboardSummary.empty.totalBookings, 0);
      expect(DashboardSummary.empty.upcomingEvents, isEmpty);
    });
  });

  group('Booking', () {
    test('computes outstanding balance and paid status', () {
      final partlyPaid = _booking(
        id: '1',
        eventDate: DateTime(2027, 1, 1),
        total: 100000,
        advance: 40000,
      );
      final fullyPaid = _booking(
        id: '2',
        eventDate: DateTime(2027, 1, 1),
        total: 100000,
        advance: 100000,
      );

      expect(partlyPaid.outstandingAmount, 60000);
      expect(partlyPaid.isFullyPaid, isFalse);
      expect(fullyPaid.outstandingAmount, 0);
      expect(fullyPaid.isFullyPaid, isTrue);
    });

    test('derives payment status from the advance collected', () {
      final unpaid = _booking(
        id: 'unpaid',
        eventDate: DateTime(2027, 1, 1),
        total: 100000,
        advance: 0,
      );
      final partlyPaid = _booking(
        id: 'partly-paid',
        eventDate: DateTime(2027, 1, 1),
        total: 100000,
        advance: 40000,
      );
      final fullyPaid = _booking(
        id: 'paid',
        eventDate: DateTime(2027, 1, 1),
        total: 100000,
        advance: 100000,
      );

      expect(unpaid.paymentStatus, PaymentStatus.unpaid);
      expect(partlyPaid.paymentStatus, PaymentStatus.partiallyPaid);
      expect(fullyPaid.paymentStatus, PaymentStatus.paid);
    });
  });
}
