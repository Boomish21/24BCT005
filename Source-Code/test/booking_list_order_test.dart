import 'package:flutter_test/flutter_test.dart';
import 'package:notifyloop/features/bookings/domain/booking_list_order.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';

Booking _booking({required String id, required DateTime eventDate}) {
  return Booking(
    id: id,
    eventTitle: 'Event $id',
    customerName: 'Customer $id',
    eventDate: eventDate,
    totalAmount: 100000,
    advanceAmount: 40000,
  );
}

void main() {
  final today = DateTime(2026, 12, 24, 15, 30);

  group('sortBookingsForList', () {
    test('returns an empty list when there are no bookings', () {
      expect(sortBookingsForList(const [], today: today), isEmpty);
    });

    test(
      'puts upcoming events soonest first and past events most recent first',
      () {
        final ordered = sortBookingsForList([
          _booking(id: 'past-old', eventDate: DateTime(2026, 10, 1)),
          _booking(id: 'later', eventDate: DateTime(2027, 2, 1)),
          _booking(id: 'past-recent', eventDate: DateTime(2026, 12, 20)),
          _booking(id: 'soon', eventDate: DateTime(2026, 12, 26)),
          _booking(id: 'today', eventDate: DateTime(2026, 12, 24)),
        ], today: today);

        expect(ordered.map((booking) => booking.id), [
          'today',
          'soon',
          'later',
          'past-recent',
          'past-old',
        ]);
      },
    );

    test('treats any time on today as upcoming, not past', () {
      final ordered = sortBookingsForList([
        _booking(id: 'tomorrow', eventDate: DateTime(2026, 12, 25)),
        _booking(id: 'today-late', eventDate: DateTime(2026, 12, 24, 23, 59)),
        _booking(id: 'today-early', eventDate: DateTime(2026, 12, 24, 0, 1)),
      ], today: today);

      expect(ordered.map((booking) => booking.id), [
        'today-early',
        'today-late',
        'tomorrow',
      ]);
    });
  });
}
