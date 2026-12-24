import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/features/bookings/presentation/booking_details_screen.dart';
import 'package:notifyloop/features/bookings/presentation/bookings_screen.dart';
import 'package:notifyloop/features/bookings/presentation/widgets/booking_card.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';

DateTime _dayOffset(int days) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + days);
}

Booking _booking({
  required String id,
  required String eventTitle,
  required String customerName,
  required DateTime eventDate,
  int totalAmount = 100000,
  int advanceAmount = 40000,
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

InMemoryBookingRepository _repository() {
  return InMemoryBookingRepository(
    initialBookings: [
      _booking(
        id: 'BK-1001',
        eventTitle: 'Sharma Wedding Reception',
        customerName: 'Ananya & Rohit Sharma',
        eventDate: _dayOffset(2),
        totalAmount: 250000,
        advanceAmount: 75000,
      ),
      _booking(
        id: 'BK-1002',
        eventTitle: 'TechNova Annual Summit',
        customerName: 'TechNova Solutions',
        eventDate: _dayOffset(10),
        totalAmount: 400000,
        advanceAmount: 150000,
      ),
      _booking(
        id: 'BK-1003',
        eventTitle: 'Sharma Sangeet Night',
        customerName: 'Kavya & Dev Iyer',
        eventDate: _dayOffset(5),
        totalAmount: 180000,
        advanceAmount: 50000,
      ),
      _booking(
        id: 'BK-1004',
        eventTitle: 'Kapoor Engagement Ceremony',
        customerName: 'Neha & Arjun Kapoor',
        eventDate: _dayOffset(-3),
        totalAmount: 150000,
        advanceAmount: 150000,
      ),
    ],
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

Future<void> _enterSearch(WidgetTester tester, String query) async {
  final field = find.byKey(BookingsScreen.searchFieldKey);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, query);
  await tester.pumpAndSettle();
}

String _searchText(WidgetTester tester) {
  final field = tester.widget<TextField>(
    find.byKey(BookingsScreen.searchFieldKey),
  );
  return field.controller!.text;
}

List<String> _cardIds(WidgetTester tester) {
  return tester
      .widgetList<BookingCard>(find.byType(BookingCard))
      .map((card) => card.booking.id)
      .toList();
}

void main() {
  group('Search bookings', () {
    testWidgets(
      'filters live by client, event name and booking id case-insensitively '
      'and keeps the booking order',
      (tester) async {
        await _pumpApp(tester, _repository());
        await _openBookingsTab(tester);

        expect(find.byKey(BookingsScreen.searchFieldKey), findsOneWidget);
        expect(find.byKey(BookingsScreen.clearSearchButtonKey), findsNothing);
        expect(_cardIds(tester), ['BK-1001', 'BK-1003', 'BK-1002', 'BK-1004']);

        // Client name, case-insensitive.
        await _enterSearch(tester, 'ANANYA');
        expect(_cardIds(tester), ['BK-1001']);
        expect(find.text('Sharma Wedding Reception'), findsOneWidget);
        expect(find.text('Sharma Sangeet Night'), findsNothing);
        expect(find.text('TechNova Annual Summit'), findsNothing);
        expect(find.text('Kapoor Engagement Ceremony'), findsNothing);
        expect(find.byKey(BookingsScreen.clearSearchButtonKey), findsOneWidget);

        // Replacing the query updates results immediately. Matching event names
        // keep the existing upcoming-first order.
        await _enterSearch(tester, 'sHaRmA');
        expect(_cardIds(tester), ['BK-1001', 'BK-1003']);
        expect(find.text('Sharma Wedding Reception'), findsOneWidget);
        expect(find.text('Sharma Sangeet Night'), findsOneWidget);
        expect(find.text('TechNova Annual Summit'), findsNothing);
        expect(find.text('Kapoor Engagement Ceremony'), findsNothing);

        // Booking id, including a partial match.
        await _enterSearch(tester, 'bk-1002');
        expect(_cardIds(tester), ['BK-1002']);
        expect(find.text('TechNova Annual Summit'), findsOneWidget);

        await _enterSearch(tester, '1004');
        expect(_cardIds(tester), ['BK-1004']);
        expect(find.text('Kapoor Engagement Ceremony'), findsOneWidget);

        // Clearing restores every booking in its original order.
        await tester.tap(find.byKey(BookingsScreen.clearSearchButtonKey));
        await tester.pumpAndSettle();
        expect(_searchText(tester), isEmpty);
        expect(find.byKey(BookingsScreen.clearSearchButtonKey), findsNothing);
        expect(_cardIds(tester), ['BK-1001', 'BK-1003', 'BK-1002', 'BK-1004']);
        expect(find.text('Sharma Wedding Reception'), findsOneWidget);
        expect(find.text('TechNova Annual Summit'), findsOneWidget);
      },
    );

    testWidgets(
      'opens the matching booking details and keeps the search on return',
      (tester) async {
        await _pumpApp(tester, _repository());
        await _openBookingsTab(tester);
        await _enterSearch(tester, 'SHARMA');

        expect(_cardIds(tester), ['BK-1001', 'BK-1003']);

        final result = find.text('Sharma Sangeet Night');
        await tester.ensureVisible(result);
        await tester.pumpAndSettle();
        await tester.tap(result);
        await tester.pumpAndSettle();

        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(find.text('Booking details'), findsOneWidget);
        expect(find.text('BK-1003'), findsOneWidget);
        expect(find.text('Sharma Sangeet Night'), findsOneWidget);
        expect(find.text('Kavya & Dev Iyer'), findsOneWidget);
        expect(find.text('Sharma Wedding Reception'), findsNothing);

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.byType(BookingsScreen), findsOneWidget);
        expect(_searchText(tester), 'SHARMA');
        expect(find.byKey(BookingsScreen.clearSearchButtonKey), findsOneWidget);
        expect(_cardIds(tester), ['BK-1001', 'BK-1003']);
      },
    );

    testWidgets('shows No bookings found and clears the search', (
      tester,
    ) async {
      await _pumpApp(tester, _repository());
      await _openBookingsTab(tester);
      await _enterSearch(tester, 'not-a-real-booking');

      expect(find.text('No bookings found'), findsOneWidget);
      expect(
        find.text(
          'No bookings match "not-a-real-booking". Try a different client '
          'name, event name or booking ID.',
        ),
        findsOneWidget,
      );
      expect(find.byType(BookingCard), findsNothing);
      expect(_searchText(tester), 'not-a-real-booking');
      expect(find.byKey(BookingsScreen.clearSearchButtonKey), findsOneWidget);

      // The empty state's clear action restores the full list.
      final clearAction = find.text('Clear search');
      await tester.ensureVisible(clearAction);
      await tester.pumpAndSettle();
      await tester.tap(clearAction);
      await tester.pumpAndSettle();

      expect(find.text('No bookings found'), findsNothing);
      expect(_searchText(tester), isEmpty);
      expect(find.byKey(BookingsScreen.clearSearchButtonKey), findsNothing);
      expect(_cardIds(tester), ['BK-1001', 'BK-1003', 'BK-1002', 'BK-1004']);
    });

    testWidgets('search field and no-results state fit a narrow phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpApp(tester, _repository());
      await _openBookingsTab(tester);
      expect(tester.takeException(), isNull);

      await _enterSearch(tester, 'sharma');
      expect(tester.takeException(), isNull);
      expect(_cardIds(tester), ['BK-1001', 'BK-1003']);

      await _enterSearch(tester, 'zzzzz');
      expect(tester.takeException(), isNull);
      expect(find.text('No bookings found'), findsOneWidget);

      final clearAction = find.text('Clear search');
      await tester.ensureVisible(clearAction);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
