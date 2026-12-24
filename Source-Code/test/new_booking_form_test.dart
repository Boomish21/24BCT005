import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/core/formatters/formatters.dart';
import 'package:notifyloop/features/bookings/presentation/booking_form_screen.dart';
import 'package:notifyloop/features/bookings/presentation/widgets/booking_card.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';

Future<void> _pumpApp(WidgetTester tester, BookingRepository repository) async {
  await tester.pumpWidget(NotifyloopApp(repository: repository));
  await tester.pumpAndSettle();
}

Future<void> _openNewBookingForm(WidgetTester tester) async {
  await tester.tap(find.text('New booking'));
  await tester.pumpAndSettle();
  expect(find.byType(BookingFormScreen), findsOneWidget);
}

Future<void> _enterField(WidgetTester tester, Key key, String value) async {
  final field = find.byKey(key);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, value);
  await tester.pump();
}

Future<void> _pickDate(WidgetTester tester, Key key) async {
  final field = find.byKey(key);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _tapSave(WidgetTester tester) async {
  final button = find.byKey(BookingFormScreen.saveButtonKey);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  group('New booking form', () {
    testWidgets('validates required fields and payment amounts', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository();
      await _pumpApp(tester, repository);

      await _openNewBookingForm(tester);
      await _tapSave(tester);

      expect(find.text('Enter the client name'), findsOneWidget);
      expect(find.text('Enter the phone number'), findsOneWidget);
      expect(find.text('Enter the event name'), findsOneWidget);
      expect(find.text('Select the event date'), findsOneWidget);
      expect(find.text('Enter the total amount'), findsOneWidget);
      expect(find.text('Enter the advance paid'), findsOneWidget);
      expect(find.text('Select the balance due date'), findsOneWidget);
      expect(await repository.fetchBookings(), isEmpty);

      // A zero total is rejected, and an advance above the total is rejected.
      await _enterField(tester, BookingFormScreen.totalAmountFieldKey, '0');
      await _enterField(tester, BookingFormScreen.advancePaidFieldKey, '5000');
      await _tapSave(tester);

      expect(
        find.text('Enter a total amount greater than zero'),
        findsOneWidget,
      );

      await _enterField(
        tester,
        BookingFormScreen.totalAmountFieldKey,
        '100000',
      );
      await _enterField(
        tester,
        BookingFormScreen.advancePaidFieldKey,
        '150000',
      );
      await _tapSave(tester);

      expect(
        find.text('Advance paid cannot exceed the total amount'),
        findsOneWidget,
      );
      expect(await repository.fetchBookings(), isEmpty);
    });

    testWidgets('calculates the outstanding balance automatically', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository();
      await _pumpApp(tester, repository);
      await _openNewBookingForm(tester);

      expect(find.text(formatMoney(0)), findsOneWidget);

      await _enterField(
        tester,
        BookingFormScreen.totalAmountFieldKey,
        '100000',
      );
      await _enterField(tester, BookingFormScreen.advancePaidFieldKey, '40000');

      expect(find.text(formatMoney(60000)), findsOneWidget);

      await _enterField(
        tester,
        BookingFormScreen.advancePaidFieldKey,
        '100000',
      );

      expect(find.text(formatMoney(0)), findsOneWidget);
      expect(find.text('Paid in full'), findsOneWidget);
    });

    testWidgets(
      'saves through the repository and updates Dashboard and Bookings',
      (tester) async {
        final repository = InMemoryBookingRepository();
        await _pumpApp(tester, repository);

        await _openNewBookingForm(tester);

        await _enterField(
          tester,
          BookingFormScreen.clientNameFieldKey,
          'Priya Mehta',
        );
        await _enterField(
          tester,
          BookingFormScreen.phoneFieldKey,
          '9876543210',
        );
        await _enterField(
          tester,
          BookingFormScreen.eventNameFieldKey,
          'Mehta Birthday Celebration',
        );
        await _pickDate(tester, BookingFormScreen.eventDateFieldKey);
        await _enterField(
          tester,
          BookingFormScreen.totalAmountFieldKey,
          '85000',
        );
        await _enterField(
          tester,
          BookingFormScreen.advancePaidFieldKey,
          '30000',
        );
        await _pickDate(tester, BookingFormScreen.balanceDueDateFieldKey);
        await _tapSave(tester);

        expect(find.byType(BookingFormScreen), findsNothing);

        final saved = await repository.fetchBookings();
        expect(saved, hasLength(1));
        final booking = saved.single;
        expect(booking.id, 'BK-1001');
        expect(booking.customerName, 'Priya Mehta');
        expect(booking.phoneNumber, '9876543210');
        expect(booking.eventTitle, 'Mehta Birthday Celebration');
        expect(booking.totalAmount, 85000);
        expect(booking.advanceAmount, 30000);
        expect(booking.outstandingAmount, 55000);
        expect(booking.paymentStatus, PaymentStatus.partiallyPaid);
        expect(booking.balanceDueDate, isNotNull);

        // Dashboard reflects the newly saved booking.
        expect(find.text('Total bookings'), findsOneWidget);
        expect(find.text(formatMoney(30000)), findsOneWidget);
        expect(find.text(formatMoney(55000)), findsOneWidget);
        expect(find.text('Mehta Birthday Celebration'), findsOneWidget);

        // Bookings screen lists the new booking too.
        await tester.tap(find.byIcon(Icons.event_note_outlined));
        await tester.pumpAndSettle();

        expect(find.byType(BookingCard), findsOneWidget);
        expect(find.text('Mehta Birthday Celebration'), findsOneWidget);
        expect(find.text('Priya Mehta'), findsOneWidget);
        expect(find.text(formatMoney(85000)), findsOneWidget);
        expect(find.text('Advance paid'), findsOneWidget);
      },
    );

    testWidgets('saving from the Bookings tab refreshes the list', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository();
      await _pumpApp(tester, repository);

      await tester.tap(find.byIcon(Icons.event_note_outlined));
      await tester.pumpAndSettle();
      expect(find.text('No bookings yet'), findsOneWidget);

      await _openNewBookingForm(tester);
      await _enterField(
        tester,
        BookingFormScreen.clientNameFieldKey,
        'TechNova Solutions',
      );
      await _enterField(tester, BookingFormScreen.phoneFieldKey, '9988776655');
      await _enterField(
        tester,
        BookingFormScreen.eventNameFieldKey,
        'TechNova Annual Summit',
      );
      await _pickDate(tester, BookingFormScreen.eventDateFieldKey);
      await _enterField(
        tester,
        BookingFormScreen.totalAmountFieldKey,
        '400000',
      );
      await _enterField(
        tester,
        BookingFormScreen.advancePaidFieldKey,
        '400000',
      );
      await _pickDate(tester, BookingFormScreen.balanceDueDateFieldKey);
      await _tapSave(tester);

      expect(find.text('No bookings yet'), findsNothing);
      expect(find.byType(BookingCard), findsOneWidget);
      expect(find.text('TechNova Annual Summit'), findsOneWidget);
      expect(find.text('TechNova Solutions'), findsOneWidget);
      expect(find.text(formatMoney(400000)), findsOneWidget);
      expect(find.text('Paid in full'), findsOneWidget);
    });
  });
}
