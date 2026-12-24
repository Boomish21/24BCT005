import 'package:flutter_test/flutter_test.dart';
import 'package:notifyloop/features/balance_due/domain/balance_due_tracker.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';

final DateTime _today = DateTime(2026, 6, 15, 14, 30);

Booking _booking({
  required String id,
  required String eventTitle,
  required DateTime dueDate,
  int totalAmount = 100000,
  int advanceAmount = 40000,
}) {
  return Booking(
    id: id,
    eventTitle: eventTitle,
    customerName: 'Client $id',
    eventDate: DateTime(2026, 6, 1),
    totalAmount: totalAmount,
    advanceAmount: advanceAmount,
    balanceDueDate: dueDate,
  );
}

void main() {
  group('BalanceDueTracker', () {
    test(
      'groups outstanding balances into overdue, due today and due soon',
      () {
        final overdueEarly = _booking(
          id: 'BK-1001',
          eventTitle: 'Earliest overdue',
          dueDate: DateTime(2026, 6, 10),
        );
        final overdueLate = _booking(
          id: 'BK-1002',
          eventTitle: 'Latest overdue',
          dueDate: DateTime(2026, 6, 14, 23, 59),
        );
        final dueToday = _booking(
          id: 'BK-1003',
          eventTitle: 'Due today',
          dueDate: DateTime(2026, 6, 15, 23, 59),
        );
        final dueTomorrow = _booking(
          id: 'BK-1004',
          eventTitle: 'Due tomorrow',
          dueDate: DateTime(2026, 6, 16),
        );
        final dueInSevenDays = _booking(
          id: 'BK-1005',
          eventTitle: 'Due in seven days',
          dueDate: DateTime(2026, 6, 22, 23, 59),
        );
        final dueInEightDays = _booking(
          id: 'BK-1006',
          eventTitle: 'Too far out',
          dueDate: DateTime(2026, 6, 23),
        );
        final paidPastDue = _booking(
          id: 'BK-1007',
          eventTitle: 'Already paid',
          dueDate: DateTime(2026, 6, 12),
          advanceAmount: 100000,
        );

        final tracker = BalanceDueTracker.fromBookings([
          dueInEightDays,
          dueToday,
          paidPastDue,
          dueInSevenDays,
          overdueLate,
          dueTomorrow,
          overdueEarly,
        ], today: _today);

        expect(tracker.overdue.map((booking) => booking.id), [
          'BK-1001',
          'BK-1002',
        ]);
        expect(tracker.dueToday.map((booking) => booking.id), ['BK-1003']);
        expect(tracker.dueSoon.map((booking) => booking.id), [
          'BK-1004',
          'BK-1005',
        ]);
        expect(tracker.totalCount, 5);
        expect(tracker.isEmpty, isFalse);
        expect(tracker.totalOutstanding, 300000);

        expect(tracker.groups.map((group) => group.bucket).toList(), [
          BalanceDueBucket.overdue,
          BalanceDueBucket.dueToday,
          BalanceDueBucket.dueSoon,
        ]);
        expect(tracker.groups[0].totalOutstanding, 120000);
        expect(tracker.groups[1].totalOutstanding, 60000);
        expect(tracker.groups[2].totalOutstanding, 120000);

        expect(tracker.daysUntilDue(overdueEarly), -5);
        expect(tracker.daysUntilDue(overdueLate), -1);
        expect(tracker.daysUntilDue(dueToday), 0);
        expect(tracker.daysUntilDue(dueTomorrow), 1);
        expect(tracker.daysUntilDue(dueInSevenDays), 7);
      },
    );

    test('uses the event date when no balance due date was recorded', () {
      final fallback = Booking(
        id: 'BK-2001',
        eventTitle: 'Legacy booking',
        customerName: 'Legacy Client',
        eventDate: DateTime(2026, 6, 18),
        totalAmount: 50000,
        advanceAmount: 10000,
      );
      final sameDayLaterTitle = _booking(
        id: 'BK-2002',
        eventTitle: 'Zeta Reception',
        dueDate: DateTime(2026, 6, 20),
      );
      final sameDayEarlierTitle = _booking(
        id: 'BK-2003',
        eventTitle: 'Alpha Reception',
        dueDate: DateTime(2026, 6, 20),
      );

      final tracker = BalanceDueTracker.fromBookings([
        sameDayLaterTitle,
        fallback,
        sameDayEarlierTitle,
      ], today: _today);

      expect(fallback.balanceDueDate, DateTime(2026, 6, 18));
      expect(tracker.dueSoon.map((booking) => booking.id).toList(), [
        'BK-2001',
        'BK-2003',
        'BK-2002',
      ]);
      expect(tracker.daysUntilDue(fallback), 3);
    });

    test('returns an empty tracker when there is nothing to collect soon', () {
      final tracker = BalanceDueTracker.fromBookings(const [], today: _today);

      expect(tracker.isEmpty, isTrue);
      expect(tracker.totalCount, 0);
      expect(tracker.totalOutstanding, 0);
      expect(tracker.groups, hasLength(3));
      expect(tracker.groups.every((group) => group.isEmpty), isTrue);
    });
  });
}
