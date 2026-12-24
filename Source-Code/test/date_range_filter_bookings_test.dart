import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/features/bookings/domain/booking_filter.dart';
import 'package:notifyloop/features/bookings/domain/booking_search.dart';
import 'package:notifyloop/features/bookings/domain/booking_sort.dart';
import 'package:notifyloop/features/bookings/presentation/bookings_screen.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';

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

Future<void> _openBookingsTab(
  WidgetTester tester,
  BookingRepository repository,
) async {
  await tester.pumpWidget(NotifyloopApp(repository: repository));
  await tester.pumpAndSettle();
  await tester.tap(find.byIcon(Icons.event_note_outlined));
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('filterBookingsByDateRange', () {
    final before = _booking(
      id: 'BK-1',
      eventTitle: 'Before Event',
      customerName: 'A',
      eventDate: DateTime(2026, 5, 9, 23, 59),
      totalAmount: 10000,
      advanceAmount: 0,
    );
    final onStart = _booking(
      id: 'BK-2',
      eventTitle: 'Start Event',
      customerName: 'B',
      eventDate: DateTime(2026, 5, 10, 0, 0),
      totalAmount: 20000,
      advanceAmount: 10000,
    );
    final middle = _booking(
      id: 'BK-3',
      eventTitle: 'Middle Event',
      customerName: 'C',
      eventDate: DateTime(2026, 5, 12, 14, 30),
      totalAmount: 30000,
      advanceAmount: 30000,
    );
    final onEnd = _booking(
      id: 'BK-4',
      eventTitle: 'End Event',
      customerName: 'D',
      eventDate: DateTime(2026, 5, 15, 22, 15),
      totalAmount: 40000,
      advanceAmount: 20000,
    );
    final after = _booking(
      id: 'BK-5',
      eventTitle: 'After Event',
      customerName: 'E',
      eventDate: DateTime(2026, 5, 16, 0, 1),
      totalAmount: 50000,
      advanceAmount: 0,
    );
    final all = [before, onStart, middle, onEnd, after];

    test('includes both start and end dates regardless of time of day', () {
      final result = filterBookingsByDateRange(
        all,
        startDate: DateTime(2026, 5, 10, 12),
        endDate: DateTime(2026, 5, 15, 8),
      );
      expect(result.map((b) => b.id).toList(), ['BK-2', 'BK-3', 'BK-4']);
    });

    test('returns all bookings when both bounds are null', () {
      expect(filterBookingsByDateRange(all), all);
    });

    test('combines with search, payment status filter and sorting', () {
      final combined = sortBookings(
        filterBookingsByDateRange(
          filterBookingsByPaymentStatus(
            searchBookings(all, 'Event'),
            BookingPaymentFilter.advancePaid,
          ),
          startDate: DateTime(2026, 5, 10),
          endDate: DateTime(2026, 5, 15),
        ),
        option: BookingSortOption.highestOutstanding,
      );
      expect(combined.map((b) => b.id).toList(), ['BK-4', 'BK-2']);
    });
  });

  group('Date range filter on BookingsScreen', () {
    testWidgets('filters by selected inclusive range and clears filter', (
      tester,
    ) async {
      final now = DateTime.now();
      final inRange = DateTime(now.year, now.month, 10);
      final outOfRange = DateTime(now.year, now.month, 25);

      final repository = InMemoryBookingRepository(
        initialBookings: [
          _booking(
            id: 'BK-101',
            eventTitle: 'In Range Wedding',
            customerName: 'Alpha',
            eventDate: inRange,
            totalAmount: 100000,
            advanceAmount: 40000,
          ),
          _booking(
            id: 'BK-102',
            eventTitle: 'Out Of Range Gala',
            customerName: 'Beta',
            eventDate: outOfRange,
            totalAmount: 80000,
            advanceAmount: 0,
          ),
        ],
      );

      await _openBookingsTab(tester, repository);
      expect(find.text('In Range Wedding'), findsOneWidget);
      expect(find.text('Out Of Range Gala'), findsOneWidget);
      expect(find.text('Event dates: Any date'), findsOneWidget);

      await tester.tap(find.byKey(BookingsScreen.dateRangeButtonKey));
      await tester.pumpAndSettle();

      // Select day 10 as both start and end date (inclusive single-day range).
      await tester.tap(find.text('10').first);
      await tester.pump();
      await tester.tap(find.text('10').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('In Range Wedding'), findsOneWidget);
      expect(find.text('Out Of Range Gala'), findsNothing);
      expect(
        find.byKey(BookingsScreen.clearDateFilterButtonKey),
        findsOneWidget,
      );

      await tester.tap(find.byKey(BookingsScreen.clearDateFilterButtonKey));
      await tester.pumpAndSettle();

      expect(find.text('In Range Wedding'), findsOneWidget);
      expect(find.text('Out Of Range Gala'), findsOneWidget);
      expect(find.text('Event dates: Any date'), findsOneWidget);
    });
  });
}
