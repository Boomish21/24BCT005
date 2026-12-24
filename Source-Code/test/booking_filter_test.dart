import 'package:flutter_test/flutter_test.dart';
import 'package:notifyloop/features/bookings/domain/booking_filter.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';

Booking _booking({
  required String id,
  required int totalAmount,
  required int advanceAmount,
}) {
  return Booking(
    id: id,
    eventTitle: 'Event $id',
    customerName: 'Client $id',
    eventDate: DateTime(2027, 1, 1),
    totalAmount: totalAmount,
    advanceAmount: advanceAmount,
  );
}

void main() {
  final bookings = [
    _booking(id: 'advance', totalAmount: 100000, advanceAmount: 40000),
    _booking(id: 'unpaid', totalAmount: 100000, advanceAmount: 0),
    _booking(id: 'paid', totalAmount: 100000, advanceAmount: 100000),
    _booking(id: 'advance-2', totalAmount: 50000, advanceAmount: 10000),
  ];

  group('filterBookingsByPaymentStatus', () {
    test('returns every booking in order for the All filter', () {
      expect(
        filterBookingsByPaymentStatus(
          bookings,
          BookingPaymentFilter.all,
        ).map((booking) => booking.id),
        ['advance', 'unpaid', 'paid', 'advance-2'],
      );
    });

    test('keeps only unpaid bookings in their incoming order', () {
      expect(
        filterBookingsByPaymentStatus(
          bookings,
          BookingPaymentFilter.unpaid,
        ).map((booking) => booking.id),
        ['unpaid'],
      );
    });

    test('keeps only advance paid bookings in their incoming order', () {
      expect(
        filterBookingsByPaymentStatus(
          bookings,
          BookingPaymentFilter.advancePaid,
        ).map((booking) => booking.id),
        ['advance', 'advance-2'],
      );
    });

    test('keeps only paid in full bookings in their incoming order', () {
      final withSecondPaid = [
        ...bookings,
        _booking(id: 'paid-2', totalAmount: 80000, advanceAmount: 80000),
      ];

      expect(
        filterBookingsByPaymentStatus(
          withSecondPaid,
          BookingPaymentFilter.paidInFull,
        ).map((booking) => booking.id),
        ['paid', 'paid-2'],
      );
    });

    test('returns an empty list when no booking matches the status', () {
      expect(
        filterBookingsByPaymentStatus([
          _booking(id: 'unpaid', totalAmount: 100000, advanceAmount: 0),
        ], BookingPaymentFilter.paidInFull),
        isEmpty,
      );
    });
  });
}
