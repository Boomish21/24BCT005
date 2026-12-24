import 'package:flutter_test/flutter_test.dart';
import 'package:notifyloop/features/bookings/domain/booking_search.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';

Booking _booking({
  required String id,
  required String eventTitle,
  required String customerName,
}) {
  return Booking(
    id: id,
    eventTitle: eventTitle,
    customerName: customerName,
    eventDate: DateTime(2027, 1, 1),
    totalAmount: 100000,
    advanceAmount: 40000,
  );
}

void main() {
  final bookings = [
    _booking(
      id: 'BK-1003',
      eventTitle: 'Sharma Sangeet Night',
      customerName: 'Kavya & Dev Iyer',
    ),
    _booking(
      id: 'BK-1002',
      eventTitle: 'TechNova Annual Summit',
      customerName: 'TechNova Solutions',
    ),
    _booking(
      id: 'BK-1001',
      eventTitle: 'Sharma Wedding Reception',
      customerName: 'Ananya & Rohit Sharma',
    ),
    _booking(
      id: 'BK-1004',
      eventTitle: 'Mehta Birthday Celebration',
      customerName: 'Priya Mehta',
    ),
  ];

  group('searchBookings', () {
    test(
      'matches client names, event names and booking ids case-insensitively',
      () {
        expect(
          searchBookings(bookings, 'ANANYA').map((booking) => booking.id),
          ['BK-1001'],
        );
        expect(
          searchBookings(bookings, 'technova').map((booking) => booking.id),
          ['BK-1002'],
        );
        expect(
          searchBookings(bookings, 'sangeet').map((booking) => booking.id),
          ['BK-1003'],
        );
        expect(
          searchBookings(
            bookings,
            'WEDDING RECEPTION',
          ).map((booking) => booking.id),
          ['BK-1001'],
        );
        expect(
          searchBookings(bookings, 'bk-1004').map((booking) => booking.id),
          ['BK-1004'],
        );
        expect(searchBookings(bookings, '1002').map((booking) => booking.id), [
          'BK-1002',
        ]);
      },
    );

    test('keeps the incoming order for multiple matches and trimming', () {
      final results = searchBookings(bookings, '  SHARMA  ');

      expect(results.map((booking) => booking.id), ['BK-1003', 'BK-1001']);
    });

    test(
      'returns every booking in order for a blank query and none on a miss',
      () {
        expect(searchBookings(bookings, '').map((booking) => booking.id), [
          'BK-1003',
          'BK-1002',
          'BK-1001',
          'BK-1004',
        ]);
        expect(searchBookings(bookings, '   ').map((booking) => booking.id), [
          'BK-1003',
          'BK-1002',
          'BK-1001',
          'BK-1004',
        ]);
        expect(searchBookings(bookings, 'no-such-booking'), isEmpty);
      },
    );
  });
}
