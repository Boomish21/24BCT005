import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';

DateTime _dayOffset(int days) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + days);
}

Booking _booking({
  String id = 'BK-1001',
  String eventTitle = 'Sharma Wedding Reception',
  String customerName = 'Ananya & Rohit Sharma',
  required DateTime eventDate,
  required int totalAmount,
  required int advanceAmount,
}) {
  return Booking(
    id: id,
    eventTitle: eventTitle,
    customerName: customerName,
    eventDate: eventDate,
    totalAmount: totalAmount,
    advanceAmount: advanceAmount,
  );
}

Future<void> _pumpApp(WidgetTester tester, BookingRepository repository) async {
  await tester.pumpWidget(NotifyloopApp(repository: repository));
  await tester.pumpAndSettle();
}

class _FlakyRepository implements BookingRepository {
  _FlakyRepository(this._stored);

  List<Booking> _stored;
  int fetchCount = 0;

  @override
  Future<List<Booking>> fetchBookings() async {
    fetchCount++;
    if (fetchCount == 1) {
      throw StateError('Temporary failure');
    }
    return List.unmodifiable(_stored);
  }

  @override
  Future<void> replaceAll(List<Booking> bookings) async {
    _stored = List.of(bookings);
  }
}

void main() {
  group('DashboardScreen', () {
    testWidgets('shows brand, metrics and upcoming events with data', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository(
        initialBookings: [
          _booking(
            eventDate: _dayOffset(5),
            totalAmount: 250000,
            advanceAmount: 75000,
          ),
          _booking(
            id: 'BK-1002',
            eventTitle: 'Kapoor Engagement Ceremony',
            customerName: 'Neha & Arjun Kapoor',
            eventDate: _dayOffset(-3),
            totalAmount: 150000,
            advanceAmount: 150000,
          ),
        ],
      );

      await _pumpApp(tester, repository);

      expect(find.text('Notifyloop'), findsOneWidget);
      // Page heading plus the Dashboard navigation destination.
      expect(find.text('Dashboard'), findsNWidgets(2));

      // Four headline metrics: total bookings, advances received,
      // outstanding balances and upcoming events.
      expect(find.text('Total bookings'), findsOneWidget);
      expect(find.text('Advances received'), findsOneWidget);
      expect(find.text('Outstanding balances'), findsOneWidget);
      expect(find.text('Upcoming events'), findsNWidgets(2));

      // Two bookings: ₹2,25,000 received and ₹1,75,000 outstanding.
      expect(find.text('₹2,25,000'), findsOneWidget);
      expect(find.text('₹1,75,000'), findsOneWidget);

      // Upcoming events list: the future event is shown, the past one is not.
      expect(find.text('Sharma Wedding Reception'), findsOneWidget);
      expect(find.text('Ananya & Rohit Sharma'), findsOneWidget);
      expect(find.text('In 5 days'), findsOneWidget);
      expect(find.text('₹1,75,000 due'), findsOneWidget);
      expect(find.text('Kapoor Engagement Ceremony'), findsNothing);
      expect(find.text('No upcoming events'), findsNothing);
    });

    testWidgets('shows empty state with no data and loads sample data', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository();
      await _pumpApp(tester, repository);

      expect(find.text('Notifyloop'), findsOneWidget);
      expect(find.text('No bookings yet'), findsOneWidget);
      expect(find.text('Load sample data'), findsOneWidget);
      expect(find.text('Total bookings'), findsNothing);
      expect(find.byTooltip('More options'), findsNothing);

      await tester.tap(find.text('Load sample data'));
      await tester.pumpAndSettle();

      expect(find.text('No bookings yet'), findsNothing);
      expect(find.text('Total bookings'), findsOneWidget);
      expect(find.text('Advances received'), findsOneWidget);
      expect(find.text('Outstanding balances'), findsOneWidget);

      // Sample bookings: 5 total, ₹4,55,000 received, ₹6,10,000 outstanding.
      expect(find.text('₹4,55,000'), findsOneWidget);
      expect(find.text('₹6,10,000'), findsOneWidget);
      expect(find.text('Sharma Wedding Reception'), findsOneWidget);
      expect(find.byTooltip('More options'), findsOneWidget);
    });

    testWidgets('shows upcoming events empty state when all events are past', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository(
        initialBookings: [
          _booking(
            eventDate: _dayOffset(-2),
            totalAmount: 150000,
            advanceAmount: 150000,
          ),
        ],
      );

      await _pumpApp(tester, repository);

      // Metrics still render, since a booking exists.
      expect(find.text('Total bookings'), findsOneWidget);
      expect(find.text('₹1,50,000'), findsOneWidget);
      expect(find.text('All payments settled'), findsOneWidget);
      expect(find.text('Nothing on the calendar'), findsOneWidget);

      // The events section shows its own empty state.
      expect(find.text('No upcoming events'), findsOneWidget);
      expect(find.text('Sharma Wedding Reception'), findsNothing);
      expect(find.text('Paid in full'), findsNothing);
    });

    testWidgets(
      'clearing bookings asks for confirmation and empties dashboard',
      (tester) async {
        final repository = InMemoryBookingRepository(
          initialBookings: [
            _booking(
              eventDate: _dayOffset(4),
              totalAmount: 100000,
              advanceAmount: 40000,
            ),
          ],
        );
        await _pumpApp(tester, repository);

        // Open the menu and back out of the confirmation dialog.
        await tester.tap(find.byTooltip('More options'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Clear all bookings'));
        await tester.pumpAndSettle();
        expect(find.text('Clear all bookings?'), findsOneWidget);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();
        expect(find.text('Dashboard'), findsNWidgets(2));
        expect(find.text('Total bookings'), findsOneWidget);

        // Now confirm the clear.
        await tester.tap(find.byTooltip('More options'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Clear all bookings'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Clear bookings'));
        await tester.pumpAndSettle();

        expect(find.text('No bookings yet'), findsOneWidget);
        expect(find.text('Load sample data'), findsOneWidget);
        expect(find.text('Total bookings'), findsNothing);
      },
    );

    testWidgets('shows an error state and recovers on retry', (tester) async {
      final repository = _FlakyRepository([
        _booking(
          eventDate: _dayOffset(3),
          totalAmount: 100000,
          advanceAmount: 40000,
        ),
      ]);

      await _pumpApp(tester, repository);

      expect(find.text("Couldn't load your dashboard"), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text("Couldn't load your dashboard"), findsNothing);
      expect(find.text('Dashboard'), findsNWidgets(2));
      expect(find.text('₹60,000'), findsOneWidget);
      expect(repository.fetchCount, 2);
    });

    testWidgets('lays out without overflow on a narrow phone', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repository = InMemoryBookingRepository(
        initialBookings: [
          _booking(
            eventTitle: 'TechNova Annual Summit 2027',
            customerName: 'TechNova Solutions',
            eventDate: _dayOffset(120),
            totalAmount: 1250000,
            advanceAmount: 500000,
          ),
        ],
      );

      await _pumpApp(tester, repository);

      expect(tester.takeException(), isNull);
      expect(find.text('Total bookings'), findsOneWidget);
      expect(find.text('₹5,00,000'), findsOneWidget);
      expect(find.text('₹7,50,000'), findsOneWidget);
    });
  });
}
