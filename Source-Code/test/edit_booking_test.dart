import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/core/formatters/formatters.dart';
import 'package:notifyloop/features/bookings/presentation/booking_details_screen.dart';
import 'package:notifyloop/features/bookings/presentation/edit_booking_screen.dart';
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

List<BookingPayment> _paymentHistory() {
  return [
    BookingPayment(amount: 25000, date: _nextYear(1, 2), notes: 'UPI transfer'),
    BookingPayment(amount: 15000, date: _nextYear(1, 4), notes: 'Cash'),
  ];
}

Future<void> _pumpApp(WidgetTester tester, BookingRepository repository) async {
  await tester.pumpWidget(NotifyloopApp(repository: repository));
  await tester.pumpAndSettle();
}

Future<void> _openBookingsTab(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.event_note_outlined));
  await tester.pumpAndSettle();
}

Future<void> _openBookingDetailsFromBookings(WidgetTester tester) async {
  await _openBookingsTab(tester);
  final booking = find.text('Sharma Wedding Reception');
  await tester.ensureVisible(booking);
  await tester.pumpAndSettle();
  await tester.tap(booking);
  await tester.pumpAndSettle();
  expect(find.byType(BookingDetailsScreen), findsOneWidget);
}

Future<void> _openEditForm(WidgetTester tester) async {
  final button = find.byKey(BookingDetailsScreen.editButtonKey);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
  expect(find.byType(EditBookingScreen), findsOneWidget);
}

Future<void> _enterField(WidgetTester tester, Key key, String value) async {
  final field = find.byKey(key);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, value);
  await tester.pump();
}

Future<void> _pickDay(WidgetTester tester, Key key, String day) async {
  final field = find.byKey(key);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text(day));
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _tapSaveChanges(WidgetTester tester) async {
  final button = find.byKey(EditBookingScreen.saveButtonKey);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

String _fieldText(WidgetTester tester, Key key) {
  final field = tester.widget<TextFormField>(find.byKey(key));
  return field.controller!.text;
}

void main() {
  group('Booking.updateDetails', () {
    test(
      'updates editable details and keeps collected amount and payments',
      () {
        final payments = _paymentHistory();
        final booking = _booking(payments: payments);
        final newEventDate = _nextYear(2, 20);
        final newDueDate = _nextYear(2, 10);

        final updated = booking.updateDetails(
          eventTitle: 'Sharma Sangeet Night',
          customerName: 'Ananya Sharma',
          phoneNumber: '9123456780',
          eventDate: newEventDate,
          totalAmount: 120000,
          balanceDueDate: newDueDate,
        );

        expect(updated.id, 'BK-1001');
        expect(updated.eventTitle, 'Sharma Sangeet Night');
        expect(updated.customerName, 'Ananya Sharma');
        expect(updated.phoneNumber, '9123456780');
        expect(updated.eventDate, newEventDate);
        expect(updated.totalAmount, 120000);
        expect(updated.advanceAmount, 40000);
        expect(updated.outstandingAmount, 80000);
        expect(updated.paymentStatus, PaymentStatus.partiallyPaid);
        expect(updated.balanceDueDate, newDueDate);
        expect(updated.payments, hasLength(2));
        expect(updated.payments[0].amount, 25000);
        expect(updated.payments[0].notes, 'UPI transfer');
        expect(updated.payments[1].amount, 15000);
        expect(updated.payments[1].notes, 'Cash');

        // The original booking instance is unchanged.
        expect(booking.eventTitle, 'Sharma Wedding Reception');
        expect(booking.totalAmount, 100000);
      },
    );

    test('rejects a total below the amount already paid', () {
      final booking = _booking();

      expect(
        () => booking.updateDetails(
          eventTitle: booking.eventTitle,
          customerName: booking.customerName,
          phoneNumber: booking.phoneNumber,
          eventDate: booking.eventDate,
          totalAmount: 39999,
          balanceDueDate: booking.balanceDueDate,
        ),
        throwsArgumentError,
      );
    });
  });

  group('Edit booking flow', () {
    testWidgets(
      'edits every field, keeps payment history and refreshes Bookings and '
      'Dashboard',
      (tester) async {
        final now = DateTime.now();
        final repository = InMemoryBookingRepository(
          initialBookings: [_booking(payments: _paymentHistory())],
        );
        await _pumpApp(tester, repository);

        // The Dashboard starts with the original booking details.
        expect(find.text('Sharma Wedding Reception'), findsOneWidget);
        await _openBookingDetailsFromBookings(tester);
        await _openEditForm(tester);

        // The form is prefilled and does not edit the collected advance.
        expect(
          _fieldText(tester, EditBookingScreen.clientNameFieldKey),
          'Ananya & Rohit Sharma',
        );
        expect(
          _fieldText(tester, EditBookingScreen.phoneFieldKey),
          '9876543210',
        );
        expect(
          _fieldText(tester, EditBookingScreen.eventNameFieldKey),
          'Sharma Wedding Reception',
        );
        expect(
          _fieldText(tester, EditBookingScreen.eventDateFieldKey),
          formatEventDate(_nextYear(1, 12)),
        );
        expect(
          _fieldText(tester, EditBookingScreen.totalAmountFieldKey),
          '100000',
        );
        expect(
          _fieldText(tester, EditBookingScreen.balanceDueDateFieldKey),
          formatEventDate(_nextYear(1, 5)),
        );
        expect(find.text('Advance paid'), findsNothing);

        await _enterField(
          tester,
          EditBookingScreen.clientNameFieldKey,
          'Ananya Sharma',
        );
        await _enterField(
          tester,
          EditBookingScreen.phoneFieldKey,
          '9123456780',
        );
        await _enterField(
          tester,
          EditBookingScreen.eventNameFieldKey,
          'Sharma Sangeet Night',
        );
        await _pickDay(tester, EditBookingScreen.eventDateFieldKey, '20');
        await _enterField(
          tester,
          EditBookingScreen.totalAmountFieldKey,
          '120000',
        );
        await _pickDay(tester, EditBookingScreen.balanceDueDateFieldKey, '25');
        await _tapSaveChanges(tester);

        // Saving returns to the refreshed booking details screen.
        expect(find.byType(EditBookingScreen), findsNothing);
        expect(find.byType(BookingDetailsScreen), findsOneWidget);

        final newEventDate = DateTime(now.year + 1, 1, 20);
        final newDueDate = DateTime(now.year + 1, 1, 25);
        expect(find.text('Sharma Sangeet Night'), findsOneWidget);
        expect(find.text('Ananya Sharma'), findsOneWidget);
        expect(find.text('9123456780'), findsOneWidget);
        expect(find.text(formatEventDate(newEventDate)), findsOneWidget);
        expect(
          find.text('Balance due ${formatEventDate(newDueDate)}'),
          findsOneWidget,
        );
        expect(find.text(formatMoney(120000)), findsOneWidget);
        expect(find.text(formatMoney(40000)), findsOneWidget);
        expect(find.text(formatMoney(80000)), findsOneWidget);
        expect(find.text('Advance paid'), findsOneWidget);

        // Existing payment history is still shown, even though the total and
        // due date changed.
        expect(find.text('UPI transfer'), findsOneWidget);
        expect(find.text('Cash'), findsOneWidget);
        expect(find.text(formatMoney(25000)), findsOneWidget);
        expect(find.text(formatMoney(15000)), findsOneWidget);

        final stored = (await repository.fetchBookings()).single;
        expect(stored.id, 'BK-1001');
        expect(stored.eventTitle, 'Sharma Sangeet Night');
        expect(stored.customerName, 'Ananya Sharma');
        expect(stored.phoneNumber, '9123456780');
        expect(stored.eventDate, newEventDate);
        expect(stored.balanceDueDate, newDueDate);
        expect(stored.totalAmount, 120000);
        expect(stored.advanceAmount, 40000);
        expect(stored.outstandingAmount, 80000);
        expect(stored.paymentStatus, PaymentStatus.partiallyPaid);
        expect(stored.payments, hasLength(2));
        expect(stored.payments[0].amount, 25000);
        expect(stored.payments[0].date, _nextYear(1, 2));
        expect(stored.payments[0].notes, 'UPI transfer');
        expect(stored.payments[1].amount, 15000);
        expect(stored.payments[1].date, _nextYear(1, 4));
        expect(stored.payments[1].notes, 'Cash');

        // Returning to the Bookings list refreshes the card.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(BookingCard), findsOneWidget);
        expect(find.text('Sharma Sangeet Night'), findsOneWidget);
        expect(find.text('Ananya Sharma'), findsOneWidget);
        expect(find.text('Sharma Wedding Reception'), findsNothing);
        expect(find.text(formatMoney(120000)), findsOneWidget);
        expect(find.text('Advance paid'), findsOneWidget);

        // Switching to the Dashboard refreshes the totals and event card.
        await tester.tap(find.byIcon(Icons.space_dashboard_outlined));
        await tester.pumpAndSettle();
        expect(find.text('Total bookings'), findsOneWidget);
        expect(find.text('Sharma Sangeet Night'), findsOneWidget);
        expect(find.text('Ananya Sharma'), findsOneWidget);
        expect(find.text('Sharma Wedding Reception'), findsNothing);
        expect(find.text(formatMoney(40000)), findsOneWidget);
        expect(find.text(formatMoney(80000)), findsOneWidget);
      },
    );

    testWidgets(
      'prevents a total below the amount paid and allows settling at the '
      'paid amount',
      (tester) async {
        final repository = InMemoryBookingRepository(
          initialBookings: [_booking(payments: _paymentHistory())],
        );
        await _pumpApp(tester, repository);
        await _openBookingDetailsFromBookings(tester);
        await _openEditForm(tester);

        // Required fields are validated.
        await _enterField(tester, EditBookingScreen.clientNameFieldKey, '');
        await _enterField(tester, EditBookingScreen.phoneFieldKey, '   ');
        await _enterField(tester, EditBookingScreen.eventNameFieldKey, '');
        await _enterField(tester, EditBookingScreen.totalAmountFieldKey, '');
        await _tapSaveChanges(tester);

        expect(find.text('Enter the client name'), findsOneWidget);
        expect(find.text('Enter the phone number'), findsOneWidget);
        expect(find.text('Enter the event name'), findsOneWidget);
        expect(find.text('Enter the total amount'), findsOneWidget);
        expect(find.byType(EditBookingScreen), findsOneWidget);

        // Zero is rejected.
        await _enterField(tester, EditBookingScreen.totalAmountFieldKey, '0');
        await _tapSaveChanges(tester);
        expect(
          find.text('Enter a total amount greater than zero'),
          findsOneWidget,
        );

        // A total below the collected advance is rejected and not saved.
        await _enterField(
          tester,
          EditBookingScreen.totalAmountFieldKey,
          '39999',
        );
        await _tapSaveChanges(tester);
        expect(
          find.text('Total amount cannot be less than the amount already paid'),
          findsOneWidget,
        );
        expect(find.byType(EditBookingScreen), findsOneWidget);

        var stored = (await repository.fetchBookings()).single;
        expect(stored.totalAmount, 100000);
        expect(stored.advanceAmount, 40000);
        expect(stored.outstandingAmount, 60000);
        expect(stored.payments, hasLength(2));

        // Restore the required fields and lower the total to exactly what has
        // been paid: the booking becomes fully paid and history is preserved.
        await _enterField(
          tester,
          EditBookingScreen.clientNameFieldKey,
          'Ananya & Rohit Sharma',
        );
        await _enterField(
          tester,
          EditBookingScreen.phoneFieldKey,
          '9876543210',
        );
        await _enterField(
          tester,
          EditBookingScreen.eventNameFieldKey,
          'Sharma Wedding Reception',
        );
        await _enterField(
          tester,
          EditBookingScreen.totalAmountFieldKey,
          '40000',
        );
        await _tapSaveChanges(tester);

        expect(find.byType(EditBookingScreen), findsNothing);
        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(find.text('Paid in full'), findsOneWidget);
        expect(find.text(formatMoney(0)), findsOneWidget);
        expect(find.text('UPI transfer'), findsOneWidget);
        expect(find.text('Cash'), findsOneWidget);
        expect(find.text('Record payment'), findsNothing);

        stored = (await repository.fetchBookings()).single;
        expect(stored.totalAmount, 40000);
        expect(stored.advanceAmount, 40000);
        expect(stored.outstandingAmount, 0);
        expect(stored.paymentStatus, PaymentStatus.paid);
        expect(stored.payments, hasLength(2));
        expect(stored.payments[0].notes, 'UPI transfer');
        expect(stored.payments[1].notes, 'Cash');
      },
    );

    testWidgets('calendar refreshes after editing a booking event date', (
      tester,
    ) async {
      final now = DateTime.now();
      final initialDate = DateTime(now.year, now.month, 10);
      final repository = InMemoryBookingRepository(
        initialBookings: [
          _booking(
            eventDate: initialDate,
            balanceDueDate: DateTime(now.year, now.month, 5),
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
      await tester.tap(find.text('Sharma Wedding Reception'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingDetailsScreen), findsOneWidget);

      await _openEditForm(tester);
      await _enterField(
        tester,
        EditBookingScreen.clientNameFieldKey,
        'Ananya Sharma',
      );
      await _enterField(
        tester,
        EditBookingScreen.eventNameFieldKey,
        'Sharma Sangeet Night',
      );
      await _pickDay(tester, EditBookingScreen.eventDateFieldKey, '20');
      await _tapSaveChanges(tester);

      expect(find.byType(BookingDetailsScreen), findsOneWidget);
      expect(find.text('Sharma Sangeet Night'), findsOneWidget);

      // Returning to the calendar reloads the bookings. The original selected
      // date no longer has an event, and the new date shows the updated one.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(CalendarScreen), findsOneWidget);
      expect(find.text('No events on this date'), findsOneWidget);
      expect(find.text('Sharma Wedding Reception'), findsNothing);

      await tester.ensureVisible(find.text('20'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('20'));
      await tester.pumpAndSettle();
      expect(find.text('No events on this date'), findsNothing);
      expect(find.text('Sharma Sangeet Night'), findsOneWidget);
      expect(find.text('Ananya Sharma'), findsOneWidget);
    });

    testWidgets('saves edited bookings locally for the next app launch', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final repository = LocalBookingRepository(preferences: preferences);
      await repository.replaceAll([
        _booking(
          payments: [
            BookingPayment(
              amount: 40000,
              date: _nextYear(1, 3),
              notes: 'Bank transfer',
            ),
          ],
        ),
      ]);

      await _pumpApp(tester, repository);
      await _openBookingDetailsFromBookings(tester);
      await _openEditForm(tester);

      await _enterField(
        tester,
        EditBookingScreen.clientNameFieldKey,
        'Ananya Sharma',
      );
      await _enterField(tester, EditBookingScreen.phoneFieldKey, '9123456780');
      await _enterField(
        tester,
        EditBookingScreen.eventNameFieldKey,
        'Sharma Sangeet Night',
      );
      await _enterField(
        tester,
        EditBookingScreen.totalAmountFieldKey,
        '150000',
      );
      await _tapSaveChanges(tester);

      expect(find.byType(BookingDetailsScreen), findsOneWidget);

      // A fresh repository reading the same storage sees the saved edits.
      final reopened = LocalBookingRepository(preferences: preferences);
      final loaded = (await reopened.fetchBookings()).single;
      expect(loaded.id, 'BK-1001');
      expect(loaded.customerName, 'Ananya Sharma');
      expect(loaded.phoneNumber, '9123456780');
      expect(loaded.eventTitle, 'Sharma Sangeet Night');
      expect(loaded.totalAmount, 150000);
      expect(loaded.advanceAmount, 40000);
      expect(loaded.outstandingAmount, 110000);
      expect(loaded.paymentStatus, PaymentStatus.partiallyPaid);
      expect(loaded.payments, hasLength(1));
      expect(loaded.payments.single.amount, 40000);
      expect(loaded.payments.single.notes, 'Bank transfer');
    });

    testWidgets('edit screen lays out without overflow on a narrow phone', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repository = InMemoryBookingRepository(
        initialBookings: [_booking(payments: _paymentHistory())],
      );
      await _pumpApp(tester, repository);
      await _openBookingDetailsFromBookings(tester);
      expect(tester.takeException(), isNull);

      await _openEditForm(tester);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(find.byKey(EditBookingScreen.saveButtonKey));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(EditBookingScreen), findsOneWidget);
    });
  });
}
