import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/core/formatters/formatters.dart';
import 'package:notifyloop/features/bookings/presentation/booking_details_screen.dart';
import 'package:notifyloop/features/bookings/presentation/record_payment_screen.dart';
import 'package:notifyloop/features/bookings/presentation/widgets/booking_card.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';

Booking _booking({DateTime? eventDate}) {
  final now = DateTime.now();
  return Booking(
    id: 'BK-1001',
    eventTitle: 'Sharma Wedding Reception',
    customerName: 'Ananya & Rohit Sharma',
    phoneNumber: '9876543210',
    eventDate: eventDate ?? DateTime(now.year + 1, 1, 12),
    totalAmount: 100000,
    advanceAmount: 40000,
    balanceDueDate: DateTime(now.year + 1, 1, 5),
  );
}

Future<void> _pumpApp(WidgetTester tester, BookingRepository repository) async {
  await tester.pumpWidget(NotifyloopApp(repository: repository));
  await tester.pumpAndSettle();
}

Future<void> _openBookingDetails(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.event_note_outlined));
  await tester.pumpAndSettle();
  await tester.tap(find.text('Sharma Wedding Reception'));
  await tester.pumpAndSettle();
  expect(find.byType(BookingDetailsScreen), findsOneWidget);
}

Future<void> _openRecordPayment(WidgetTester tester) async {
  final button = find.text('Record payment');
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
  expect(find.byType(RecordPaymentScreen), findsOneWidget);
}

Future<void> _enterAmount(WidgetTester tester, String amount) async {
  final field = find.byKey(RecordPaymentScreen.amountFieldKey);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, amount);
  await tester.pump();
}

Future<void> _enterNotes(WidgetTester tester, String notes) async {
  final field = find.byKey(RecordPaymentScreen.notesFieldKey);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, notes);
  await tester.pump();
}

Future<void> _tapSavePayment(WidgetTester tester) async {
  final button = find.byKey(RecordPaymentScreen.saveButtonKey);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

void main() {
  group('Booking.recordPayment', () {
    test('updates collected amount, balance, status and history', () {
      final booking = _booking();
      final paidOn = DateTime(2027, 1, 8);

      final updated = booking.recordPayment(
        BookingPayment(amount: 25000, date: paidOn, notes: 'UPI transfer'),
      );

      expect(booking.advanceAmount, 40000);
      expect(updated.advanceAmount, 65000);
      expect(updated.outstandingAmount, 35000);
      expect(updated.paymentStatus, PaymentStatus.partiallyPaid);
      expect(updated.payments, hasLength(1));
      expect(updated.payments.single.amount, 25000);
      expect(updated.payments.single.date, paidOn);
      expect(updated.payments.single.notes, 'UPI transfer');
    });

    test('rejects zero and overpayments', () {
      final booking = _booking();

      expect(
        () => BookingPayment(amount: 0, date: DateTime(2027, 1, 8)),
        throwsAssertionError,
      );
      expect(
        () => booking.recordPayment(
          BookingPayment(amount: 60001, date: DateTime(2027, 1, 8)),
        ),
        throwsStateError,
      );
    });
  });

  group('Record payment flow', () {
    testWidgets(
      'records payments with optional notes and updates balance and status',
      (tester) async {
        final repository = InMemoryBookingRepository(
          initialBookings: [_booking()],
        );
        await _pumpApp(tester, repository);
        await _openBookingDetails(tester);

        expect(find.text('No payments recorded yet'), findsOneWidget);

        await _openRecordPayment(tester);
        await _enterAmount(tester, '25000');
        await _enterNotes(tester, 'UPI transfer');
        await _tapSavePayment(tester);

        expect(find.byType(RecordPaymentScreen), findsNothing);
        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(find.text('UPI transfer'), findsOneWidget);
        expect(find.text(formatMoney(25000)), findsOneWidget);
        expect(find.text(formatMoney(65000)), findsOneWidget);
        expect(find.text(formatMoney(35000)), findsOneWidget);
        expect(find.text('Advance paid'), findsOneWidget);

        var stored = (await repository.fetchBookings()).single;
        expect(stored.advanceAmount, 65000);
        expect(stored.outstandingAmount, 35000);
        expect(stored.payments, hasLength(1));
        expect(stored.payments.single.amount, 25000);
        expect(stored.payments.single.notes, 'UPI transfer');

        // Record the remaining balance without notes.
        await _openRecordPayment(tester);
        await _enterAmount(tester, '35000');
        await _tapSavePayment(tester);

        expect(find.text('Paid in full'), findsOneWidget);
        expect(find.text(formatMoney(0)), findsOneWidget);
        expect(find.text(formatMoney(35000)), findsOneWidget);
        expect(find.text('Record payment'), findsNothing);

        stored = (await repository.fetchBookings()).single;
        expect(stored.advanceAmount, 100000);
        expect(stored.outstandingAmount, 0);
        expect(stored.paymentStatus, PaymentStatus.paid);
        expect(stored.payments, hasLength(2));
        expect(stored.payments.last.amount, 35000);
        expect(stored.payments.last.notes, '');

        // Returning to the list refreshes the booking's payment status.
        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(BookingCard), findsOneWidget);
        expect(find.text('Paid in full'), findsOneWidget);
      },
    );

    testWidgets('prevents payments exceeding the outstanding balance', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository(
        initialBookings: [_booking()],
      );
      await _pumpApp(tester, repository);
      await _openBookingDetails(tester);
      await _openRecordPayment(tester);

      await _tapSavePayment(tester);
      expect(find.text('Enter the payment amount'), findsOneWidget);

      await _enterAmount(tester, '0');
      await _tapSavePayment(tester);
      expect(find.text('Enter an amount greater than zero'), findsOneWidget);

      await _enterAmount(tester, '60001');
      await _tapSavePayment(tester);
      expect(
        find.text('Payment cannot exceed the outstanding balance'),
        findsOneWidget,
      );
      expect(find.byType(RecordPaymentScreen), findsOneWidget);

      final stored = (await repository.fetchBookings()).single;
      expect(stored.advanceAmount, 40000);
      expect(stored.outstandingAmount, 60000);
      expect(stored.payments, isEmpty);
    });
  });
}
