import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/core/formatters/formatters.dart';
import 'package:notifyloop/features/bookings/presentation/widgets/booking_card.dart';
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

Future<void> _openBookingsTab(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.event_note_outlined));
  await tester.pumpAndSettle();
}

Future<void> _openDashboardTab(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.space_dashboard_outlined));
  await tester.pumpAndSettle();
}

class _ToggleFailureRepository implements BookingRepository {
  _ToggleFailureRepository(this._stored);

  List<Booking> _stored;
  bool failFetch = true;
  int fetchCount = 0;

  @override
  Future<List<Booking>> fetchBookings() async {
    fetchCount++;
    if (failFetch) {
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
  group('BookingsScreen and navigation', () {
    testWidgets('navigates from Dashboard to Bookings and shows every field', (
      tester,
    ) async {
      final upcomingDate = _dayOffset(5);
      final pastDate = _dayOffset(-3);
      final repository = InMemoryBookingRepository(
        initialBookings: [
          _booking(
            id: 'BK-1001',
            eventTitle: 'Sharma Wedding Reception',
            customerName: 'Ananya & Rohit Sharma',
            eventDate: upcomingDate,
            totalAmount: 250000,
            advanceAmount: 75000,
          ),
          _booking(
            id: 'BK-1002',
            eventTitle: 'Kapoor Engagement Ceremony',
            customerName: 'Neha & Arjun Kapoor',
            eventDate: pastDate,
            totalAmount: 150000,
            advanceAmount: 150000,
          ),
          _booking(
            id: 'BK-1003',
            eventTitle: 'TechNova Annual Summit',
            customerName: 'TechNova Solutions',
            eventDate: _dayOffset(12),
            totalAmount: 400000,
            advanceAmount: 0,
          ),
        ],
      );

      await _pumpApp(tester, repository);

      // The app opens on the Dashboard tab.
      expect(find.text('Total bookings'), findsOneWidget);
      expect(find.byType(BookingCard), findsNothing);

      await _openBookingsTab(tester);

      // The Bookings tab is selected: page title and nav label both say
      // "Bookings", and the dashboard content is no longer shown.
      expect(find.text('Bookings'), findsNWidgets(2));
      expect(find.text('Total bookings'), findsNothing);

      // Client name, event name, event date, total amount and payment status
      // are shown for each booking.
      expect(find.text('Sharma Wedding Reception'), findsOneWidget);
      expect(find.text('Ananya & Rohit Sharma'), findsOneWidget);
      expect(find.text(formatEventDate(upcomingDate)), findsOneWidget);
      expect(find.text('₹2,50,000'), findsOneWidget);
      expect(find.text('Advance paid'), findsOneWidget);

      expect(find.text('Kapoor Engagement Ceremony'), findsOneWidget);
      expect(find.text('Neha & Arjun Kapoor'), findsOneWidget);
      expect(find.text(formatEventDate(pastDate)), findsOneWidget);
      expect(find.text('₹1,50,000'), findsOneWidget);
      expect(find.text('Paid in full'), findsOneWidget);

      expect(find.text('TechNova Annual Summit'), findsOneWidget);
      expect(find.text('TechNova Solutions'), findsOneWidget);
      expect(find.text('₹4,00,000'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(BookingCard),
          matching: find.text('Unpaid'),
        ),
        findsOneWidget,
      );

      // Upcoming events come first (soonest first), then past events.
      final cardIds = tester
          .widgetList<BookingCard>(find.byType(BookingCard))
          .map((card) => card.booking.id)
          .toList();
      expect(cardIds, ['BK-1001', 'BK-1003', 'BK-1002']);

      // Navigating back returns to the Dashboard.
      await _openDashboardTab(tester);
      expect(find.text('Total bookings'), findsOneWidget);
      expect(find.text('Upcoming events'), findsNWidgets(2));
      expect(find.byType(BookingCard), findsNothing);
    });

    testWidgets('shows an empty state and can load sample data', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository();
      await _pumpApp(tester, repository);

      await _openBookingsTab(tester);

      expect(find.text('No bookings yet'), findsOneWidget);
      expect(
        find.textContaining('Client bookings will appear here'),
        findsOneWidget,
      );
      expect(find.byType(BookingCard), findsNothing);

      await tester.tap(find.text('Load sample data'));
      await tester.pumpAndSettle();

      expect(find.text('No bookings yet'), findsNothing);
      expect(find.byType(BookingCard), findsNWidgets(5));
      expect(find.text('Sharma Wedding Reception'), findsOneWidget);
      expect(find.text('Kapoor Engagement Ceremony'), findsOneWidget);
      expect(await repository.fetchBookings(), hasLength(5));
    });

    testWidgets('reflects bookings cleared from the Dashboard', (tester) async {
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

      // Clear every booking from the Dashboard overflow menu.
      await tester.tap(find.byTooltip('More options'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear all bookings'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear bookings'));
      await tester.pumpAndSettle();
      expect(find.text('No bookings yet'), findsOneWidget);

      // The shared repository is empty, so Bookings shows its empty state.
      await _openBookingsTab(tester);
      expect(find.text('No bookings yet'), findsOneWidget);
      expect(find.text('Load sample data'), findsOneWidget);
      expect(find.byType(BookingCard), findsNothing);
    });

    testWidgets('shows an error state and recovers on retry', (tester) async {
      final repository = _ToggleFailureRepository([
        _booking(
          eventDate: _dayOffset(3),
          totalAmount: 100000,
          advanceAmount: 40000,
        ),
      ]);
      await _pumpApp(tester, repository);

      await _openBookingsTab(tester);

      expect(find.text("Couldn't load your bookings"), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.byType(BookingCard), findsNothing);

      repository.failFetch = false;
      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text("Couldn't load your bookings"), findsNothing);
      expect(find.byType(BookingCard), findsOneWidget);
      expect(find.text('Sharma Wedding Reception'), findsOneWidget);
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
            customerName: 'TechNova Solutions Private Limited',
            eventDate: _dayOffset(120),
            totalAmount: 1250000,
            advanceAmount: 500000,
          ),
        ],
      );
      await _pumpApp(tester, repository);

      expect(tester.takeException(), isNull);

      await _openBookingsTab(tester);
      await tester.drag(
        find.byType(SingleChildScrollView),
        const Offset(0, -200),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('TechNova Annual Summit 2027'), findsOneWidget);
      expect(find.text('₹12,50,000'), findsOneWidget);
      expect(find.text('Advance paid'), findsOneWidget);
    });
  });
}
