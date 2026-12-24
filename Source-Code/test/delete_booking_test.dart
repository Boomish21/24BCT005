import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/core/formatters/formatters.dart';
import 'package:notifyloop/features/bookings/presentation/booking_details_screen.dart';
import 'package:notifyloop/features/bookings/presentation/widgets/booking_card.dart';
import 'package:notifyloop/features/calendar/presentation/calendar_screen.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/data/local_booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';
import 'package:shared_preferences/shared_preferences.dart';

DateTime _nextYear(int month, int day) {
  final now = DateTime.now();
  return DateTime(now.year + 1, month, day);
}

Booking _booking({
  String id = 'BK-1001',
  String eventTitle = 'Sharma Wedding Reception',
  String customerName = 'Ananya & Rohit Sharma',
  String phoneNumber = '9876543210',
  DateTime? eventDate,
  int totalAmount = 100000,
  int advanceAmount = 40000,
  DateTime? balanceDueDate,
  List<BookingPayment> payments = const [],
}) {
  return Booking(
    id: id,
    eventTitle: eventTitle,
    customerName: customerName,
    phoneNumber: phoneNumber,
    eventDate: eventDate ?? _nextYear(1, 12),
    totalAmount: totalAmount,
    advanceAmount: advanceAmount,
    balanceDueDate: balanceDueDate ?? _nextYear(1, 5),
    payments: payments,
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

Future<void> _openBookingDetails(WidgetTester tester, String eventTitle) async {
  await tester.tap(find.text(eventTitle));
  await tester.pumpAndSettle();
  expect(find.byType(BookingDetailsScreen), findsOneWidget);
}

Future<void> _openBookingDetailsFromBookings(WidgetTester tester) async {
  await _openBookingsTab(tester);
  await _openBookingDetails(tester, 'Sharma Wedding Reception');
}

Future<void> _tapDeleteButton(WidgetTester tester) async {
  final button = find.byKey(BookingDetailsScreen.deleteButtonKey);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  group('Delete booking flow', () {
    testWidgets(
      'cancelling the confirmation dialog keeps the booking and payment history',
      (tester) async {
        final now = DateTime.now();
        final payments = [
          BookingPayment(
            amount: 25000,
            date: DateTime(now.year + 1, 1, 2),
            notes: 'UPI transfer',
          ),
          BookingPayment(
            amount: 15000,
            date: DateTime(now.year + 1, 1, 4),
            notes: 'Cash',
          ),
        ];
        final repository = InMemoryBookingRepository(
          initialBookings: [_booking(payments: payments)],
        );
        await _pumpApp(tester, repository);
        await _openBookingDetailsFromBookings(tester);

        await _tapDeleteButton(tester);

        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('Delete booking?'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.textContaining('Sharma Wedding Reception'),
          ),
          findsOneWidget,
        );
        expect(find.text('Cancel'), findsOneWidget);
        expect(find.text('Delete'), findsOneWidget);

        await tester.tap(find.text('Cancel'));
        await tester.pumpAndSettle();

        expect(find.byType(AlertDialog), findsNothing);
        expect(find.text('Delete booking?'), findsNothing);
        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(find.text('Sharma Wedding Reception'), findsOneWidget);
        expect(find.text('UPI transfer'), findsOneWidget);
        expect(find.text('Cash'), findsOneWidget);

        final stored = (await repository.fetchBookings()).single;
        expect(stored.id, 'BK-1001');
        expect(stored.eventTitle, 'Sharma Wedding Reception');
        expect(stored.payments, hasLength(2));
        expect(stored.payments[0].notes, 'UPI transfer');
        expect(stored.payments[1].notes, 'Cash');
      },
    );

    testWidgets(
      'confirming deletion removes the booking locally and refreshes Bookings '
      'and Dashboard',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        final repository = LocalBookingRepository(preferences: preferences);
        final now = DateTime.now();

        final target = _booking(
          id: 'BK-1001',
          eventTitle: 'Sharma Wedding Reception',
          customerName: 'Ananya & Rohit Sharma',
          eventDate: DateTime(now.year + 1, 1, 12),
          totalAmount: 100000,
          advanceAmount: 40000,
          payments: [
            BookingPayment(
              amount: 25000,
              date: DateTime(now.year + 1, 1, 2),
              notes: 'UPI transfer',
            ),
            BookingPayment(
              amount: 15000,
              date: DateTime(now.year + 1, 1, 4),
              notes: 'Cash',
            ),
          ],
        );
        final other = _booking(
          id: 'BK-1002',
          eventTitle: 'TechNova Annual Summit',
          customerName: 'TechNova Solutions',
          phoneNumber: '9988776655',
          eventDate: DateTime(now.year + 1, 2, 20),
          totalAmount: 150000,
          advanceAmount: 50000,
          balanceDueDate: DateTime(now.year + 1, 2, 10),
        );
        await repository.replaceAll([target, other]);
        await _pumpApp(tester, repository);

        // The Dashboard starts with both bookings included in its totals.
        expect(find.text('Sharma Wedding Reception'), findsOneWidget);
        expect(find.text('TechNova Annual Summit'), findsOneWidget);
        expect(find.text(formatMoney(90000)), findsOneWidget);
        expect(find.text(formatMoney(160000)), findsOneWidget);

        await _openBookingsTab(tester);
        expect(find.byType(BookingCard), findsNWidgets(2));
        await _openBookingDetails(tester, 'Sharma Wedding Reception');
        await _tapDeleteButton(tester);

        expect(find.text('Delete booking?'), findsOneWidget);
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        // The details screen closes and the Bookings list shows only the
        // remaining booking.
        expect(find.byType(BookingDetailsScreen), findsNothing);
        expect(find.byType(BookingCard), findsOneWidget);
        expect(find.text('Sharma Wedding Reception'), findsNothing);
        expect(find.text('TechNova Annual Summit'), findsOneWidget);
        expect(find.text('TechNova Solutions'), findsOneWidget);
        expect(find.text(formatMoney(150000)), findsOneWidget);
        expect(find.text('Advance paid'), findsOneWidget);

        // The deletion was saved locally and survives a fresh repository read.
        final reopened = LocalBookingRepository(preferences: preferences);
        final persisted = await reopened.fetchBookings();
        expect(persisted, hasLength(1));
        expect(persisted.single.id, 'BK-1002');
        expect(persisted.single.eventTitle, 'TechNova Annual Summit');
        expect(persisted.single.payments, isEmpty);

        // Switching to the Dashboard refreshes its totals and event list.
        await tester.tap(find.byIcon(Icons.space_dashboard_outlined));
        await tester.pumpAndSettle();
        expect(find.text('Total bookings'), findsOneWidget);
        expect(find.text('Sharma Wedding Reception'), findsNothing);
        expect(find.text('TechNova Annual Summit'), findsOneWidget);
        expect(find.text(formatMoney(50000)), findsOneWidget);
        expect(find.text(formatMoney(100000)), findsOneWidget);
      },
    );

    testWidgets(
      'confirming deletion from calendar details refreshes calendar',
      (tester) async {
        final now = DateTime.now();
        final repository = InMemoryBookingRepository(
          initialBookings: [
            _booking(
              eventDate: DateTime(now.year, now.month, 10),
              balanceDueDate: DateTime(now.year, now.month, 5),
            ),
            _booking(
              id: 'BK-1002',
              eventTitle: 'TechNova Annual Summit',
              customerName: 'TechNova Solutions',
              eventDate: DateTime(now.year, now.month, 15),
              balanceDueDate: DateTime(now.year, now.month, 12),
            ),
          ],
        );
        await _pumpApp(tester, repository);

        await tester.tap(find.byIcon(Icons.calendar_month_outlined));
        await tester.pumpAndSettle();
        expect(find.byType(CalendarScreen), findsOneWidget);

        await tester.tap(find.text('10'));
        await tester.pumpAndSettle();
        expect(find.text('Sharma Wedding Reception'), findsOneWidget);

        await tester.ensureVisible(find.text('Sharma Wedding Reception'));
        await tester.pumpAndSettle();
        await _openBookingDetails(tester, 'Sharma Wedding Reception');

        await _tapDeleteButton(tester);
        expect(find.text('Delete booking?'), findsOneWidget);
        await tester.tap(find.text('Delete'));
        await tester.pumpAndSettle();

        // Back on the Calendar, the selected date reloads without the event.
        expect(find.byType(BookingDetailsScreen), findsNothing);
        expect(find.byType(CalendarScreen), findsOneWidget);
        expect(find.text('No events on this date'), findsOneWidget);
        expect(find.byType(BookingCard), findsNothing);
        expect(find.text('Sharma Wedding Reception'), findsNothing);

        // The other date still shows its untouched booking.
        await tester.ensureVisible(find.text('15'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('15'));
        await tester.pumpAndSettle();
        expect(find.text('No events on this date'), findsNothing);
        expect(find.byType(BookingCard), findsOneWidget);
        expect(find.text('TechNova Annual Summit'), findsOneWidget);

        final stored = await repository.fetchBookings();
        expect(stored, hasLength(1));
        expect(stored.single.id, 'BK-1002');
      },
    );
  });
}
