import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/features/bookings/domain/booking_filter.dart';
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
        eventTitle: 'Iyer Sangeet Night',
        customerName: 'Kavya & Dev Iyer',
        eventDate: _dayOffset(5),
        totalAmount: 180000,
        advanceAmount: 0,
      ),
      _booking(
        id: 'BK-1004',
        eventTitle: 'Kapoor Engagement Ceremony',
        customerName: 'Neha & Arjun Kapoor',
        eventDate: _dayOffset(-3),
        totalAmount: 150000,
        advanceAmount: 150000,
      ),
      _booking(
        id: 'BK-1005',
        eventTitle: 'Mehta Birthday Celebration',
        customerName: 'Priya Mehta',
        eventDate: _dayOffset(-1),
        totalAmount: 85000,
        advanceAmount: 85000,
      ),
      _booking(
        id: 'BK-1006',
        eventTitle: 'Sharma Corporate Gala',
        customerName: 'Rohit Sharma',
        eventDate: _dayOffset(8),
        totalAmount: 120000,
        advanceAmount: 0,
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

Future<void> _tapFilter(
  WidgetTester tester,
  BookingPaymentFilter filter,
) async {
  final chip = find.byKey(BookingsScreen.filterChipKey(filter));
  await tester.ensureVisible(chip);
  await tester.pumpAndSettle();
  await tester.tap(chip);
  await tester.pumpAndSettle();
}

Future<void> _tapText(WidgetTester tester, String text) async {
  final finder = find.text(text);
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

bool _isFilterSelected(WidgetTester tester, BookingPaymentFilter filter) {
  return tester
      .widget<ChoiceChip>(find.byKey(BookingsScreen.filterChipKey(filter)))
      .selected;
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
  group('Payment status filter on Bookings', () {
    testWidgets(
      'shows All, Unpaid, Advance Paid and Paid in Full and keeps booking order',
      (tester) async {
        await _pumpApp(tester, _repository());
        await _openBookingsTab(tester);

        for (final filter in BookingPaymentFilter.values) {
          final chip = find.byKey(BookingsScreen.filterChipKey(filter));
          expect(chip, findsOneWidget);
          expect(
            find.descendant(of: chip, matching: find.text(filter.label)),
            findsOneWidget,
          );
        }
        expect(_isFilterSelected(tester, BookingPaymentFilter.all), isTrue);
        expect(_isFilterSelected(tester, BookingPaymentFilter.unpaid), isFalse);
        expect(
          _isFilterSelected(tester, BookingPaymentFilter.advancePaid),
          isFalse,
        );
        expect(
          _isFilterSelected(tester, BookingPaymentFilter.paidInFull),
          isFalse,
        );

        // Upcoming events soonest first, then past events most recent first.
        expect(_cardIds(tester), [
          'BK-1001',
          'BK-1003',
          'BK-1006',
          'BK-1002',
          'BK-1005',
          'BK-1004',
        ]);

        await _tapFilter(tester, BookingPaymentFilter.unpaid);
        expect(_isFilterSelected(tester, BookingPaymentFilter.all), isFalse);
        expect(_isFilterSelected(tester, BookingPaymentFilter.unpaid), isTrue);
        expect(_cardIds(tester), ['BK-1003', 'BK-1006']);
        expect(
          find.descendant(
            of: find.byType(BookingCard),
            matching: find.text('Unpaid'),
          ),
          findsNWidgets(2),
        );

        await _tapFilter(tester, BookingPaymentFilter.advancePaid);
        expect(
          _isFilterSelected(tester, BookingPaymentFilter.advancePaid),
          isTrue,
        );
        expect(_cardIds(tester), ['BK-1001', 'BK-1002']);
        expect(
          find.descendant(
            of: find.byType(BookingCard),
            matching: find.text('Advance paid'),
          ),
          findsNWidgets(2),
        );

        await _tapFilter(tester, BookingPaymentFilter.paidInFull);
        expect(
          _isFilterSelected(tester, BookingPaymentFilter.paidInFull),
          isTrue,
        );
        expect(_cardIds(tester), ['BK-1005', 'BK-1004']);
        expect(
          find.descendant(
            of: find.byType(BookingCard),
            matching: find.text('Paid in full'),
          ),
          findsNWidgets(2),
        );

        await _tapFilter(tester, BookingPaymentFilter.all);
        expect(_isFilterSelected(tester, BookingPaymentFilter.all), isTrue);
        expect(_cardIds(tester), [
          'BK-1001',
          'BK-1003',
          'BK-1006',
          'BK-1002',
          'BK-1005',
          'BK-1004',
        ]);
      },
    );

    testWidgets(
      'combines the payment status filter with search and clears each independently',
      (tester) async {
        await _pumpApp(tester, _repository());
        await _openBookingsTab(tester);

        await _enterSearch(tester, 'SHARMA');
        expect(_cardIds(tester), ['BK-1001', 'BK-1006']);

        await _tapFilter(tester, BookingPaymentFilter.advancePaid);
        expect(_cardIds(tester), ['BK-1001']);

        await _tapFilter(tester, BookingPaymentFilter.unpaid);
        expect(_cardIds(tester), ['BK-1006']);

        await _tapFilter(tester, BookingPaymentFilter.paidInFull);
        expect(find.byType(BookingCard), findsNothing);
        expect(find.text('No bookings found'), findsOneWidget);
        expect(
          find.text(
            'No bookings match "SHARMA" with the Paid in Full payment status. '
            'Try a different search or payment status.',
          ),
          findsOneWidget,
        );
        expect(find.text('Clear search'), findsOneWidget);
        expect(find.text('Clear filter'), findsOneWidget);

        // Clearing the filter keeps the search query and its matches.
        await _tapText(tester, 'Clear filter');
        expect(_isFilterSelected(tester, BookingPaymentFilter.all), isTrue);
        expect(_searchText(tester), 'SHARMA');
        expect(_cardIds(tester), ['BK-1001', 'BK-1006']);

        // Applying a filter with no search matches again, then clearing only
        // the search keeps the filter active.
        await _tapFilter(tester, BookingPaymentFilter.paidInFull);
        expect(find.text('No bookings found'), findsOneWidget);
        await _tapText(tester, 'Clear search');
        expect(_searchText(tester), isEmpty);
        expect(
          _isFilterSelected(tester, BookingPaymentFilter.paidInFull),
          isTrue,
        );
        expect(_cardIds(tester), ['BK-1005', 'BK-1004']);

        await _tapFilter(tester, BookingPaymentFilter.all);
        expect(_cardIds(tester), [
          'BK-1001',
          'BK-1003',
          'BK-1006',
          'BK-1002',
          'BK-1005',
          'BK-1004',
        ]);
      },
    );

    testWidgets(
      'shows an empty state when no booking matches the selected status and clears the filter',
      (tester) async {
        final repository = InMemoryBookingRepository(
          initialBookings: [
            _booking(
              id: 'BK-2001',
              eventTitle: 'Sharma Wedding Reception',
              customerName: 'Ananya & Rohit Sharma',
              eventDate: _dayOffset(2),
              totalAmount: 250000,
              advanceAmount: 75000,
            ),
            _booking(
              id: 'BK-2002',
              eventTitle: 'Iyer Sangeet Night',
              customerName: 'Kavya & Dev Iyer',
              eventDate: _dayOffset(5),
              totalAmount: 180000,
              advanceAmount: 0,
            ),
          ],
        );

        await _pumpApp(tester, repository);
        await _openBookingsTab(tester);
        await _tapFilter(tester, BookingPaymentFilter.paidInFull);

        expect(find.byType(BookingCard), findsNothing);
        expect(find.text('No bookings found'), findsOneWidget);
        expect(
          find.text(
            'No bookings match the Paid in Full payment status. '
            'Try a different payment status.',
          ),
          findsOneWidget,
        );
        expect(find.text('Clear search'), findsNothing);
        expect(find.text('Clear filter'), findsOneWidget);

        await _tapText(tester, 'Clear filter');

        expect(find.text('No bookings found'), findsNothing);
        expect(_isFilterSelected(tester, BookingPaymentFilter.all), isTrue);
        expect(_cardIds(tester), ['BK-2001', 'BK-2002']);
      },
    );

    testWidgets(
      'keeps the selected filter after opening booking details and returning',
      (tester) async {
        await _pumpApp(tester, _repository());
        await _openBookingsTab(tester);
        await _enterSearch(tester, 'sharma');
        await _tapFilter(tester, BookingPaymentFilter.unpaid);

        expect(_cardIds(tester), ['BK-1006']);

        final result = find.text('Sharma Corporate Gala');
        await tester.ensureVisible(result);
        await tester.pumpAndSettle();
        await tester.tap(result);
        await tester.pumpAndSettle();

        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(find.text('Booking details'), findsOneWidget);
        expect(find.text('BK-1006'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();

        expect(find.byType(BookingsScreen), findsOneWidget);
        expect(_searchText(tester), 'sharma');
        expect(_isFilterSelected(tester, BookingPaymentFilter.unpaid), isTrue);
        expect(_cardIds(tester), ['BK-1006']);
      },
    );

    testWidgets(
      'filter chips and combined empty state fit a narrow phone without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await _pumpApp(tester, _repository());
        await _openBookingsTab(tester);
        expect(tester.takeException(), isNull);

        await _tapFilter(tester, BookingPaymentFilter.paidInFull);
        expect(tester.takeException(), isNull);
        expect(_cardIds(tester), ['BK-1005', 'BK-1004']);

        await _enterSearch(tester, 'sharma');
        expect(tester.takeException(), isNull);
        expect(find.text('No bookings found'), findsOneWidget);

        final clearFilter = find.text('Clear filter');
        await tester.ensureVisible(clearFilter);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        final clearSearch = find.text('Clear search');
        await tester.ensureVisible(clearSearch);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );
  });
}
