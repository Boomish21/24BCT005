import 'package:flutter_test/flutter_test.dart';
import 'package:notifyloop/features/bookings/domain/booking_list_order.dart';
import 'package:notifyloop/features/bookings/domain/booking_sort.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';

Booking _booking({
  required String id,
  required String eventTitle,
  required DateTime eventDate,
  DateTime? balanceDueDate,
  int totalAmount = 100000,
  int advanceAmount = 40000,
}) {
  return Booking(
    id: id,
    eventTitle: eventTitle,
    customerName: 'Client $id',
    eventDate: eventDate,
    totalAmount: totalAmount,
    advanceAmount: advanceAmount,
    balanceDueDate: balanceDueDate,
  );
}

void main() {
  final today = DateTime(2026, 6, 15, 14, 30);

  group('sortBookings', () {
    test('uses the Bookings default order for Default order', () {
      final bookings = [
        _booking(
          id: 'past-recent',
          eventTitle: 'Past recent',
          eventDate: DateTime(2026, 6, 14),
        ),
        _booking(
          id: 'future-later',
          eventTitle: 'Future later',
          eventDate: DateTime(2026, 6, 25),
        ),
        _booking(
          id: 'past-old',
          eventTitle: 'Past old',
          eventDate: DateTime(2026, 6, 10),
        ),
        _booking(
          id: 'future-soon',
          eventTitle: 'Future soon',
          eventDate: DateTime(2026, 6, 17),
        ),
      ];

      final sorted = sortBookings(bookings, today: today);

      expect(
        sorted.map((booking) => booking.id),
        sortBookingsForList(
          bookings,
          today: today,
        ).map((booking) => booking.id),
      );
      expect(sorted.map((booking) => booking.id), [
        'future-soon',
        'future-later',
        'past-recent',
        'past-old',
      ]);
    });

    test('sorts by event date ascending by calendar day', () {
      final bookings = [
        _booking(
          id: 'same-day-zeta',
          eventTitle: 'Zeta Reception',
          eventDate: DateTime(2026, 7, 10, 9),
        ),
        _booking(
          id: 'earliest',
          eventTitle: 'Midyear Gala',
          eventDate: DateTime(2026, 6, 20, 23, 59),
        ),
        _booking(
          id: 'same-day-alpha',
          eventTitle: 'Alpha Reception',
          eventDate: DateTime(2026, 7, 10, 18),
        ),
      ];

      final sorted = sortBookings(
        bookings,
        option: BookingSortOption.eventDate,
        today: today,
      );

      expect(sorted.map((booking) => booking.id), [
        'earliest',
        'same-day-alpha',
        'same-day-zeta',
      ]);
    });

    test(
      'sorts by balance due date ascending and falls back to event date',
      () {
        final bookings = [
          _booking(
            id: 'later-due',
            eventTitle: 'Later due',
            eventDate: DateTime(2026, 6, 1),
            balanceDueDate: DateTime(2026, 7, 1),
          ),
          _booking(
            id: 'fallback-due',
            eventTitle: 'Fallback due',
            eventDate: DateTime(2026, 6, 20),
          ),
          _booking(
            id: 'earliest-due',
            eventTitle: 'Earliest due',
            eventDate: DateTime(2026, 5, 1),
            balanceDueDate: DateTime(2026, 6, 15, 23, 59),
          ),
        ];

        final sorted = sortBookings(
          bookings,
          option: BookingSortOption.balanceDueDate,
          today: today,
        );

        expect(sorted.map((booking) => booking.id), [
          'earliest-due',
          'fallback-due',
          'later-due',
        ]);
      },
    );

    test('sorts by highest and lowest outstanding balance', () {
      final bookings = [
        _booking(
          id: 'sixty-thousand',
          eventTitle: 'Sixty thousand',
          eventDate: DateTime(2026, 6, 20),
          totalAmount: 100000,
          advanceAmount: 40000,
        ),
        _booking(
          id: 'fully-paid',
          eventTitle: 'Fully paid',
          eventDate: DateTime(2026, 6, 20),
          totalAmount: 80000,
          advanceAmount: 80000,
        ),
        _booking(
          id: 'one-lakh',
          eventTitle: 'One lakh',
          eventDate: DateTime(2026, 6, 20),
          totalAmount: 200000,
          advanceAmount: 100000,
        ),
        _booking(
          id: 'fifty-thousand',
          eventTitle: 'Fifty thousand',
          eventDate: DateTime(2026, 6, 20),
          totalAmount: 50000,
          advanceAmount: 0,
        ),
      ];

      final highest = sortBookings(
        bookings,
        option: BookingSortOption.highestOutstanding,
        today: today,
      );
      final lowest = sortBookings(
        bookings,
        option: BookingSortOption.lowestOutstanding,
        today: today,
      );

      expect(highest.map((booking) => booking.id), [
        'one-lakh',
        'sixty-thousand',
        'fifty-thousand',
        'fully-paid',
      ]);
      expect(lowest.map((booking) => booking.id), [
        'fully-paid',
        'fifty-thousand',
        'sixty-thousand',
        'one-lakh',
      ]);
    });

    test('returns an empty list when there are no bookings', () {
      expect(
        sortBookings(const [], option: BookingSortOption.eventDate),
        isEmpty,
      );
    });
  });
}
