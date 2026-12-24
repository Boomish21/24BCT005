import 'package:flutter_test/flutter_test.dart';
import 'package:notifyloop/features/dashboard/data/local_booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';
import 'package:shared_preferences/shared_preferences.dart';

Booking _booking({
  String id = 'BK-2001',
  String eventTitle = 'Sharma Wedding Reception',
  String customerName = 'Ananya & Rohit Sharma',
  String phoneNumber = '9876543210',
  DateTime? eventDate,
  int totalAmount = 250000,
  int advanceAmount = 75000,
  DateTime? balanceDueDate,
  List<BookingPayment> payments = const [],
}) {
  return Booking(
    id: id,
    eventTitle: eventTitle,
    customerName: customerName,
    phoneNumber: phoneNumber,
    eventDate: eventDate ?? DateTime(2027, 1, 12),
    totalAmount: totalAmount,
    advanceAmount: advanceAmount,
    balanceDueDate: balanceDueDate ?? DateTime(2027, 1, 5),
    payments: payments,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('LocalBookingRepository', () {
    test('saves bookings and loads them again in a new instance', () async {
      final preferences = await SharedPreferences.getInstance();
      final repository = LocalBookingRepository(
        preferences: preferences,
        seedBookings: () => [_booking()],
      );

      final saved = [
        _booking(),
        _booking(
          id: 'BK-2002',
          eventTitle: 'Iyer Sangeet Night',
          customerName: 'Kavya & Dev Iyer',
          phoneNumber: '9123456780',
          eventDate: DateTime(2027, 2, 3),
          totalAmount: 180000,
          advanceAmount: 180000,
          balanceDueDate: DateTime(2027, 1, 20),
          payments: [
            BookingPayment(
              amount: 100000,
              date: DateTime(2027, 1, 3),
              notes: 'Bank transfer',
            ),
            BookingPayment(amount: 80000, date: DateTime(2027, 1, 20)),
          ],
        ),
      ];

      await repository.replaceAll(saved);
      expect(await repository.fetchBookings(), hasLength(2));

      // A fresh repository simulating an app relaunch reads the same data.
      final reopened = LocalBookingRepository(
        preferences: preferences,
        seedBookings: () => [_booking(id: 'SHOULD-NOT-SEED')],
      );
      final loaded = await reopened.fetchBookings();

      expect(loaded, hasLength(2));
      final first = loaded[0];
      expect(first.id, 'BK-2001');
      expect(first.eventTitle, 'Sharma Wedding Reception');
      expect(first.customerName, 'Ananya & Rohit Sharma');
      expect(first.phoneNumber, '9876543210');
      expect(first.eventDate, DateTime(2027, 1, 12));
      expect(first.totalAmount, 250000);
      expect(first.advanceAmount, 75000);
      expect(first.outstandingAmount, 175000);
      expect(first.balanceDueDate, DateTime(2027, 1, 5));

      final second = loaded[1];
      expect(second.id, 'BK-2002');
      expect(second.customerName, 'Kavya & Dev Iyer');
      expect(second.phoneNumber, '9123456780');
      expect(second.eventDate, DateTime(2027, 2, 3));
      expect(second.totalAmount, 180000);
      expect(second.advanceAmount, 180000);
      expect(second.paymentStatus, PaymentStatus.paid);
      expect(second.balanceDueDate, DateTime(2027, 1, 20));
      expect(second.payments, hasLength(2));
      expect(second.payments[0].amount, 100000);
      expect(second.payments[0].date, DateTime(2027, 1, 3));
      expect(second.payments[0].notes, 'Bank transfer');
      expect(second.payments[1].amount, 80000);
      expect(second.payments[1].notes, '');
    });

    test('persists payments recorded against a stored booking', () async {
      final preferences = await SharedPreferences.getInstance();
      final repository = LocalBookingRepository(
        preferences: preferences,
        seedBookings: () => [
          _booking(id: 'BK-3001', totalAmount: 100000, advanceAmount: 40000),
        ],
      );

      final current = (await repository.fetchBookings()).single;
      final updated = current.recordPayment(
        BookingPayment(
          amount: 30000,
          date: DateTime(2027, 1, 8),
          notes: 'UPI transfer',
        ),
      );
      await repository.replaceAll([updated]);

      final reopened = LocalBookingRepository(preferences: preferences);
      final loaded = (await reopened.fetchBookings()).single;

      expect(loaded.advanceAmount, 70000);
      expect(loaded.outstandingAmount, 30000);
      expect(loaded.paymentStatus, PaymentStatus.partiallyPaid);
      expect(loaded.payments, hasLength(1));
      expect(loaded.payments.single.amount, 30000);
      expect(loaded.payments.single.date, DateTime(2027, 1, 8));
      expect(loaded.payments.single.notes, 'UPI transfer');
    });

    test(
      'seeds sample bookings once and never duplicates on restart',
      () async {
        final preferences = await SharedPreferences.getInstance();
        var seedCalls = 0;
        final seeded = _booking();

        final firstLaunch = LocalBookingRepository(
          preferences: preferences,
          seedBookings: () {
            seedCalls++;
            return [seeded];
          },
        );

        final firstLoad = await firstLaunch.fetchBookings();
        expect(firstLoad, hasLength(1));
        expect(seedCalls, 1);

        // Repeated reads on the same instance do not seed again.
        expect(await firstLaunch.fetchBookings(), hasLength(1));
        expect(seedCalls, 1);

        // Reopening the app with the same storage must not seed again.
        final secondLaunch = LocalBookingRepository(
          preferences: preferences,
          seedBookings: () {
            seedCalls++;
            return [seeded, _booking(id: 'BK-DUPLICATE')];
          },
        );

        final secondLoad = await secondLaunch.fetchBookings();
        expect(secondLoad, hasLength(1));
        expect(secondLoad.single.id, 'BK-2001');
        expect(seedCalls, 1);
      },
    );

    test('keeps cleared bookings empty after reopening', () async {
      final preferences = await SharedPreferences.getInstance();
      final repository = LocalBookingRepository(
        preferences: preferences,
        seedBookings: () => [_booking()],
      );

      expect(await repository.fetchBookings(), hasLength(1));
      await repository.replaceAll(const []);
      expect(await repository.fetchBookings(), isEmpty);

      final reopened = LocalBookingRepository(
        preferences: preferences,
        seedBookings: () => [_booking(id: 'SHOULD-NOT-SEED')],
      );
      expect(await reopened.fetchBookings(), isEmpty);
    });

    test('seeds the bundled sample bookings on a first run', () async {
      final preferences = await SharedPreferences.getInstance();
      final repository = LocalBookingRepository(preferences: preferences);

      final bookings = await repository.fetchBookings();

      expect(bookings, hasLength(5));
      expect(bookings.map((booking) => booking.id).toSet(), hasLength(5));
    });
  });
}
