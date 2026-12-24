import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/core/formatters/formatters.dart';
import 'package:notifyloop/features/bookings/presentation/booking_details_screen.dart';
import 'package:notifyloop/features/bookings/presentation/widgets/booking_card.dart';
import 'package:notifyloop/features/calendar/presentation/calendar_screen.dart';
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

class _FlakyCalendarRepository implements BookingRepository {
  _FlakyCalendarRepository(this._stored);

  List<Booking> _stored;
  int fetchCount = 0;
  bool failNextFetch = false;

  @override
  Future<List<Booking>> fetchBookings() async {
    fetchCount++;
    if (failNextFetch) {
      failNextFetch = false;
      throw StateError('Temporary failure');
    }
    return List.unmodifiable(_stored);
  }

  @override
  Future<void> replaceAll(List<Booking> bookings) async {
    _stored = List.of(bookings);
  }
}

Future<void> _pumpApp(WidgetTester tester, BookingRepository repository) async {
  await tester.pumpWidget(NotifyloopApp(repository: repository));
  await tester.pumpAndSettle();
}

Future<void> _openCalendarTab(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.calendar_month_outlined));
  await tester.pumpAndSettle();
  expect(find.byType(CalendarScreen), findsOneWidget);
}

void main() {
  group('Event calendar', () {
    testWidgets(
      'shows monthly bookings, date events, empty dates and opens details',
      (tester) async {
        final now = DateTime.now();
        final currentMonth = DateTime(now.year, now.month);
        final nextMonth = DateTime(now.year, now.month + 1);

        final repository = InMemoryBookingRepository(
          initialBookings: [
            _booking(
              id: 'BK-1001',
              eventTitle: 'Sharma Wedding Reception',
              customerName: 'Ananya & Rohit Sharma',
              eventDate: DateTime(now.year, now.month, 10, 18),
              totalAmount: 250000,
              advanceAmount: 75000,
            ),
            _booking(
              id: 'BK-1002',
              eventTitle: 'TechNova Annual Summit',
              customerName: 'TechNova Solutions',
              eventDate: DateTime(nextMonth.year, nextMonth.month, 20),
              totalAmount: 400000,
              advanceAmount: 150000,
            ),
          ],
        );

        await _pumpApp(tester, repository);
        await _openCalendarTab(tester);

        expect(find.byType(CalendarScreen), findsOneWidget);
        expect(find.text('Calendar'), findsNWidgets(2));
        expect(find.text(formatMonthYear(currentMonth)), findsOneWidget);

        // A date without bookings shows the empty state.
        await tester.tap(find.text('11'));
        await tester.pumpAndSettle();
        expect(find.text('No events on this date'), findsOneWidget);
        expect(find.byType(BookingCard), findsNothing);

        // Selecting the event date lists that day's bookings.
        await tester.tap(find.text('10'));
        await tester.pumpAndSettle();
        expect(find.text('No events on this date'), findsNothing);
        expect(find.byType(BookingCard), findsOneWidget);
        expect(find.text('Sharma Wedding Reception'), findsOneWidget);
        expect(find.text('Ananya & Rohit Sharma'), findsOneWidget);

        // Tapping the event opens the existing booking details screen.
        await tester.ensureVisible(find.text('Sharma Wedding Reception'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sharma Wedding Reception'));
        await tester.pumpAndSettle();
        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(find.text('Booking details'), findsOneWidget);
        expect(find.text('Ananya & Rohit Sharma'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(CalendarScreen), findsOneWidget);

        // Move to the next month and select its event date.
        await tester.ensureVisible(find.byTooltip('Next month'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Next month'));
        await tester.pumpAndSettle();
        expect(find.text(formatMonthYear(nextMonth)), findsOneWidget);
        expect(find.text('TechNova Annual Summit'), findsNothing);

        await tester.ensureVisible(find.text('20'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('20'));
        await tester.pumpAndSettle();
        expect(find.text('TechNova Annual Summit'), findsOneWidget);
        expect(find.text('TechNova Solutions'), findsOneWidget);

        // Navigate back to the previous month.
        await tester.ensureVisible(find.byTooltip('Previous month'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Previous month'));
        await tester.pumpAndSettle();
        expect(find.text(formatMonthYear(currentMonth)), findsOneWidget);
      },
    );

    testWidgets('calendar shows an error state and recovers on retry', (
      tester,
    ) async {
      final now = DateTime.now();
      final repository = _FlakyCalendarRepository([
        _booking(
          id: 'BK-1001',
          eventTitle: 'Sharma Wedding Reception',
          customerName: 'Ananya & Rohit Sharma',
          eventDate: DateTime(now.year, now.month, 10),
          totalAmount: 250000,
          advanceAmount: 75000,
        ),
      ]);

      await _pumpApp(tester, repository);
      repository.failNextFetch = true;
      await _openCalendarTab(tester);

      expect(find.text("Couldn't load your calendar"), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text("Couldn't load your calendar"), findsNothing);
      expect(find.text(formatMonthYear(now)), findsOneWidget);
      expect(find.text('10'), findsOneWidget);
      expect(repository.fetchCount, 3);
    });
  });
}
