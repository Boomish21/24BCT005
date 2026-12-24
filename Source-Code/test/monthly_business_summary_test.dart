import 'package:flutter_test/flutter_test.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';
import 'package:notifyloop/features/monthly_summary/domain/monthly_business_summary.dart';

Booking _booking({
  required String id,
  required DateTime eventDate,
  int totalAmount = 100000,
  int advanceAmount = 40000,
}) {
  return Booking(
    id: id,
    eventTitle: 'Event $id',
    customerName: 'Client $id',
    eventDate: eventDate,
    totalAmount: totalAmount,
    advanceAmount: advanceAmount,
  );
}

void main() {
  group('MonthlyBusinessSummary', () {
    test('groups bookings by the month of their event date', () {
      final summaries = MonthlyBusinessSummary.groupByMonth([
        _booking(
          id: 'may',
          eventDate: DateTime(2026, 5, 31, 23, 59),
          totalAmount: 90000,
          advanceAmount: 30000,
        ),
        _booking(
          id: 'june-start',
          eventDate: DateTime(2026, 6, 1),
          totalAmount: 100000,
          advanceAmount: 40000,
        ),
        _booking(
          id: 'june-middle',
          eventDate: DateTime(2026, 6, 15, 18, 30),
          totalAmount: 250000,
          advanceAmount: 100000,
        ),
        _booking(
          id: 'june-end',
          eventDate: DateTime(2026, 6, 30, 23, 59),
          totalAmount: 50000,
          advanceAmount: 50000,
        ),
        _booking(
          id: 'july',
          eventDate: DateTime(2026, 7, 1),
          totalAmount: 200000,
          advanceAmount: 60000,
        ),
        _booking(
          id: 'next-year',
          eventDate: DateTime(2027, 1, 10),
          totalAmount: 300000,
          advanceAmount: 120000,
        ),
      ]);

      expect(summaries.keys, [
        DateTime(2026, 5),
        DateTime(2026, 6),
        DateTime(2026, 7),
        DateTime(2027, 1),
      ]);

      final june = summaries[DateTime(2026, 6)]!;
      expect(june.month, DateTime(2026, 6));
      expect(june.hasBookings, isTrue);
      expect(june.totalBookings, 3);
      expect(june.totalBookingValue, 400000);
      expect(june.totalAmountPaid, 190000);
      expect(june.totalOutstandingBalance, 210000);
      expect(june.hasOutstandingBalance, isTrue);

      final may = summaries[DateTime(2026, 5)]!;
      expect(may.totalBookings, 1);
      expect(may.totalBookingValue, 90000);
      expect(may.totalAmountPaid, 30000);
      expect(may.totalOutstandingBalance, 60000);

      expect(() {
        summaries[DateTime(2026, 6)] = june;
      }, throwsUnsupportedError);
    });

    test('returns an empty map when there are no bookings', () {
      expect(MonthlyBusinessSummary.groupByMonth(const []), isEmpty);
    });

    test('builds one month ignoring the day and time of the month', () {
      final bookings = [
        _booking(
          id: 'may-paid',
          eventDate: DateTime(2026, 5, 10),
          totalAmount: 80000,
          advanceAmount: 80000,
        ),
        _booking(
          id: 'june-one',
          eventDate: DateTime(2026, 6, 4, 9),
          totalAmount: 120000,
          advanceAmount: 50000,
        ),
        _booking(
          id: 'june-two',
          eventDate: DateTime(2026, 6, 28, 20),
          totalAmount: 180000,
          advanceAmount: 180000,
        ),
      ];

      final june = MonthlyBusinessSummary.fromBookings(
        bookings,
        month: DateTime(2026, 6, 23, 16, 45),
      );

      expect(june.month, DateTime(2026, 6));
      expect(june.totalBookings, 2);
      expect(june.totalBookingValue, 300000);
      expect(june.totalAmountPaid, 230000);
      expect(june.totalOutstandingBalance, 70000);

      final august = MonthlyBusinessSummary.fromBookings(
        bookings,
        month: DateTime(2026, 8, 5),
      );
      expect(august.month, DateTime(2026, 8));
      expect(august.hasBookings, isFalse);
      expect(august.totalBookings, 0);
      expect(august.totalBookingValue, 0);
      expect(august.totalAmountPaid, 0);
      expect(august.totalOutstandingBalance, 0);
      expect(august.hasOutstandingBalance, isFalse);
    });

    test('handles fully paid months and year boundaries', () {
      final january = MonthlyBusinessSummary.fromBookings([
        _booking(
          id: 'jan',
          eventDate: DateTime(2027, 1, 12),
          totalAmount: 65000,
          advanceAmount: 65000,
        ),
      ], month: DateTime(2027, 1));

      expect(january.hasOutstandingBalance, isFalse);
      expect(january.totalOutstandingBalance, 0);
      expect(january.previousMonth, DateTime(2026, 12));
      expect(january.nextMonth, DateTime(2027, 2));

      final december = MonthlyBusinessSummary.empty(month: DateTime(2026, 12));
      expect(december.previousMonth, DateTime(2026, 11));
      expect(december.nextMonth, DateTime(2027, 1));
    });
  });
}
