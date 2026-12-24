import 'package:flutter_test/flutter_test.dart';
import 'package:notifyloop/features/clients/domain/client_directory.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';

Booking _booking({
  required String id,
  required String customerName,
  required String phoneNumber,
  required DateTime eventDate,
  required int totalAmount,
  required int advanceAmount,
}) {
  return Booking(
    id: id,
    eventTitle: 'Event $id',
    customerName: customerName,
    phoneNumber: phoneNumber,
    eventDate: eventDate,
    totalAmount: totalAmount,
    advanceAmount: advanceAmount,
  );
}

void main() {
  final today = DateTime(2026, 6, 15);

  group('ClientDirectory', () {
    test('is empty when there are no bookings', () {
      final directory = ClientDirectory.fromBookings(const [], today: today);

      expect(directory.isEmpty, isTrue);
      expect(directory.isNotEmpty, isFalse);
      expect(directory.clients, isEmpty);
      expect(directory.totalClients, 0);
      expect(directory.totalBookings, 0);
      expect(directory.totalOutstanding, 0);
    });

    test('groups bookings by phone number and totals each client', () {
      final directory = ClientDirectory.fromBookings([
        _booking(
          id: 'BK-1001',
          customerName: 'Ananya & Rohit Sharma',
          phoneNumber: '98765 43210',
          eventDate: DateTime(2026, 6, 20),
          totalAmount: 250000,
          advanceAmount: 75000,
        ),
        _booking(
          id: 'BK-1002',
          customerName: 'Ananya Sharma',
          phoneNumber: '98765-43210',
          eventDate: DateTime(2026, 6, 18),
          totalAmount: 100000,
          advanceAmount: 60000,
        ),
        _booking(
          id: 'BK-1003',
          customerName: 'TechNova Solutions',
          phoneNumber: '99999 11111',
          eventDate: DateTime(2026, 6, 25),
          totalAmount: 400000,
          advanceAmount: 150000,
        ),
      ], today: today);

      expect(directory.totalClients, 2);
      expect(directory.totalBookings, 3);
      expect(directory.totalOutstanding, 465000);
      expect(directory.clients.map((client) => client.name), [
        'Ananya & Rohit Sharma',
        'TechNova Solutions',
      ]);

      final ananya = directory.findByGroupKey('phone:9876543210');
      expect(ananya, isNotNull);
      expect(ananya!.phoneNumber, '98765 43210');
      expect(ananya.hasPhoneNumber, isTrue);
      expect(ananya.totalBookings, 2);
      expect(ananya.outstandingBalance, 215000);
      expect(ananya.bookings.map((booking) => booking.id), [
        'BK-1002',
        'BK-1001',
      ]);

      final techNova = directory.findByGroupKey('phone:9999911111');
      expect(techNova, isNotNull);
      expect(techNova!.totalBookings, 1);
      expect(techNova.outstandingBalance, 250000);
      expect(directory.findByGroupKey('phone:0000000000'), isNull);
    });

    test('groups bookings without a phone number by client name', () {
      final directory = ClientDirectory.fromBookings([
        _booking(
          id: 'BK-2001',
          customerName: 'Priya Mehta',
          phoneNumber: '',
          eventDate: DateTime(2026, 6, 10),
          totalAmount: 85000,
          advanceAmount: 30000,
        ),
        _booking(
          id: 'BK-2002',
          customerName: 'Priya Mehta',
          phoneNumber: '   ',
          eventDate: DateTime(2026, 6, 12),
          totalAmount: 50000,
          advanceAmount: 50000,
        ),
        _booking(
          id: 'BK-2003',
          customerName: 'Kavya & Dev Iyer',
          phoneNumber: '',
          eventDate: DateTime(2026, 6, 14),
          totalAmount: 180000,
          advanceAmount: 0,
        ),
        _booking(
          id: 'BK-2004',
          customerName: 'priya mehta',
          phoneNumber: '',
          eventDate: DateTime(2026, 6, 16),
          totalAmount: 40000,
          advanceAmount: 10000,
        ),
      ], today: today);

      expect(directory.clients.map((client) => client.groupKey), [
        'name:kavya & dev iyer',
        'name:priya mehta',
      ]);

      final priya = directory.findByGroupKey('name:priya mehta');
      expect(priya, isNotNull);
      expect(priya!.name, 'Priya Mehta');
      expect(priya.hasPhoneNumber, isFalse);
      expect(priya.phoneNumber, isEmpty);
      expect(priya.totalBookings, 3);
      expect(priya.outstandingBalance, 85000);
      expect(priya.bookings.map((booking) => booking.id), [
        'BK-2004',
        'BK-2002',
        'BK-2001',
      ]);

      final kavya = directory.findByGroupKey('name:kavya & dev iyer');
      expect(kavya, isNotNull);
      expect(kavya!.totalBookings, 1);
      expect(kavya.outstandingBalance, 180000);
      expect(kavya.hasPhoneNumber, isFalse);
    });
  });
}
