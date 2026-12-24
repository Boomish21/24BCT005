import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/features/bookings/domain/booking_filter.dart';
import 'package:notifyloop/features/bookings/domain/booking_sort.dart';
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
  DateTime? balanceDueDate,
  required int totalAmount,
  required int advanceAmount,
}) {
  return Booking(
    id: id,
    eventTitle: eventTitle,
    customerName: customerName,
    eventDate: eventDate,
    balanceDueDate: balanceDueDate,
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
        balanceDueDate: _dayOffset(10),
        totalAmount: 250000,
        advanceAmount: 75000,
      ),
      _booking(
        id: 'BK-1002',
        eventTitle: 'Iyer Sangeet Night',
        customerName: 'Kavya & Dev Iyer',
        eventDate: _dayOffset(5),
        balanceDueDate: _dayOffset(-2),
        totalAmount: 180000,
        advanceAmount: 0,
      ),
      _booking(
        id: 'BK-1003',
        eventTitle: 'TechNova Annual Summit',
        customerName: 'TechNova Solutions',
        eventDate: _dayOffset(8),
        balanceDueDate: _dayOffset(1),
        totalAmount: 400000,
        advanceAmount: 150000,
      ),
      _booking(
        id: 'BK-1004',
        eventTitle: 'Mehta Birthday Celebration',
        customerName: 'Priya Mehta',
        eventDate: _dayOffset(-1),
        balanceDueDate: _dayOffset(-5),
        totalAmount: 150000,
        advanceAmount: 150000,
      ),
      _booking(
        id: 'BK-1005',
        eventTitle: 'Kapoor Engagement Ceremony',
        customerName: 'Neha & Arjun Kapoor',
        eventDate: _dayOffset(-4),
        balanceDueDate: _dayOffset(5),
        totalAmount: 85000,
        advanceAmount: 0,
      ),
      _booking(
        id: 'BK-1006',
        eventTitle: 'Sharma Corporate Gala',
        customerName: 'Rohit Sharma',
        eventDate: _dayOffset(12),
        balanceDueDate: _dayOffset(3),
        totalAmount: 120000,
        advanceAmount: 60000,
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

Future<void> _openSortMenu(WidgetTester tester) async {
  final button = find.byKey(BookingsScreen.sortMenuButtonKey);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _selectSort(WidgetTester tester, BookingSortOption option) async {
  await _openSortMenu(tester);
  final item = find.byKey(BookingsScreen.sortOptionKey(option));
  await tester.ensureVisible(item);
  await tester.pumpAndSettle();
  await tester.tap(item);
  await tester.pumpAndSettle();
}

bool _isFilterSelected(WidgetTester tester, BookingPaymentFilter filter) {
  return tester
      .widget<ChoiceChip>(find.byKey(BookingsScreen.filterChipKey(filter)))
      .selected;
}

List<String> _cardIds(WidgetTester tester) {
  return tester
      .widgetList<BookingCard>(find.byType(BookingCard))
      .map((card) => card.booking.id)
      .toList();
}

void main() {
  group('Sort bookings', () {
    testWidgets(
      'offers every sort option and applies each order to the bookings list',
      (tester) async {
        await _pumpApp(tester, _repository());
        await _openBookingsTab(tester);

        expect(find.byKey(BookingsScreen.sortMenuButtonKey), findsOneWidget);
        expect(find.text('Sort: Default order'), findsOneWidget);
        expect(_cardIds(tester), [
          'BK-1001',
          'BK-1002',
          'BK-1003',
          'BK-1006',
          'BK-1004',
          'BK-1005',
        ]);

        await _openSortMenu(tester);
        for (final option in BookingSortOption.values) {
          expect(
            find.byKey(BookingsScreen.sortOptionKey(option)),
            findsOneWidget,
          );
          expect(find.text(option.label), findsOneWidget);
        }
        // Close the menu without changing the selection.
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        await _selectSort(tester, BookingSortOption.eventDate);
        expect(find.text('Sort: Event date'), findsOneWidget);
        expect(_cardIds(tester), [
          'BK-1005',
          'BK-1004',
          'BK-1001',
          'BK-1002',
          'BK-1003',
          'BK-1006',
        ]);

        await _selectSort(tester, BookingSortOption.balanceDueDate);
        expect(find.text('Sort: Balance due date'), findsOneWidget);
        expect(_cardIds(tester), [
          'BK-1004',
          'BK-1002',
          'BK-1003',
          'BK-1006',
          'BK-1005',
          'BK-1001',
        ]);

        await _selectSort(tester, BookingSortOption.highestOutstanding);
        expect(find.text('Sort: Highest outstanding balance'), findsOneWidget);
        expect(_cardIds(tester), [
          'BK-1003',
          'BK-1002',
          'BK-1001',
          'BK-1005',
          'BK-1006',
          'BK-1004',
        ]);

        await _selectSort(tester, BookingSortOption.lowestOutstanding);
        expect(find.text('Sort: Lowest outstanding balance'), findsOneWidget);
        expect(_cardIds(tester), [
          'BK-1004',
          'BK-1006',
          'BK-1005',
          'BK-1001',
          'BK-1002',
          'BK-1003',
        ]);

        await _selectSort(tester, BookingSortOption.defaultOrder);
        expect(find.text('Sort: Default order'), findsOneWidget);
        expect(_cardIds(tester), [
          'BK-1001',
          'BK-1002',
          'BK-1003',
          'BK-1006',
          'BK-1004',
          'BK-1005',
        ]);
      },
    );

    testWidgets(
      'sorts the results of the search query and payment status filter',
      (tester) async {
        await _pumpApp(tester, _repository());
        await _openBookingsTab(tester);

        await _tapFilter(tester, BookingPaymentFilter.advancePaid);
        expect(_cardIds(tester), ['BK-1001', 'BK-1003', 'BK-1006']);

        await _selectSort(tester, BookingSortOption.highestOutstanding);
        expect(_cardIds(tester), ['BK-1003', 'BK-1001', 'BK-1006']);

        // Search narrows the filtered set, and the selected sort still applies.
        await _enterSearch(tester, 'sharma');
        expect(_cardIds(tester), ['BK-1001', 'BK-1006']);
        expect(find.text('Sort: Highest outstanding balance'), findsOneWidget);

        await _selectSort(tester, BookingSortOption.lowestOutstanding);
        expect(_cardIds(tester), ['BK-1006', 'BK-1001']);

        // Clearing the search keeps both the filter and the selected sort.
        await tester.tap(find.byKey(BookingsScreen.clearSearchButtonKey));
        await tester.pumpAndSettle();
        expect(_cardIds(tester), ['BK-1006', 'BK-1001', 'BK-1003']);

        // Changing the filter keeps the selected sort across the full set.
        await _tapFilter(tester, BookingPaymentFilter.all);
        expect(_cardIds(tester), [
          'BK-1004',
          'BK-1006',
          'BK-1005',
          'BK-1001',
          'BK-1002',
          'BK-1003',
        ]);
        expect(find.text('Sort: Lowest outstanding balance'), findsOneWidget);

        await _selectSort(tester, BookingSortOption.balanceDueDate);
        expect(_cardIds(tester), [
          'BK-1004',
          'BK-1002',
          'BK-1003',
          'BK-1006',
          'BK-1005',
          'BK-1001',
        ]);
      },
    );

    testWidgets('keeps the selected sort when returning from booking details', (
      tester,
    ) async {
      await _pumpApp(tester, _repository());
      await _openBookingsTab(tester);

      await _tapFilter(tester, BookingPaymentFilter.advancePaid);
      await _selectSort(tester, BookingSortOption.lowestOutstanding);
      expect(_cardIds(tester), ['BK-1006', 'BK-1001', 'BK-1003']);

      final result = find.text('TechNova Annual Summit');
      await tester.ensureVisible(result);
      await tester.pumpAndSettle();
      await tester.tap(result);
      await tester.pumpAndSettle();

      expect(find.byType(BookingDetailsScreen), findsOneWidget);
      expect(find.text('Booking details'), findsOneWidget);
      expect(find.text('BK-1003'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(BookingsScreen), findsOneWidget);
      expect(
        _isFilterSelected(tester, BookingPaymentFilter.advancePaid),
        isTrue,
      );
      expect(find.text('Sort: Lowest outstanding balance'), findsOneWidget);
      expect(_cardIds(tester), ['BK-1006', 'BK-1001', 'BK-1003']);
    });

    testWidgets('sort menu fits a narrow phone without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpApp(tester, _repository());
      await _openBookingsTab(tester);
      expect(tester.takeException(), isNull);

      await _openSortMenu(tester);
      expect(tester.takeException(), isNull);

      final highest = find.byKey(
        BookingsScreen.sortOptionKey(BookingSortOption.highestOutstanding),
      );
      await tester.ensureVisible(highest);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.tap(highest);
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Sort: Highest outstanding balance'), findsOneWidget);
      expect(_cardIds(tester), [
        'BK-1003',
        'BK-1002',
        'BK-1001',
        'BK-1005',
        'BK-1006',
        'BK-1004',
      ]);
    });
  });
}
