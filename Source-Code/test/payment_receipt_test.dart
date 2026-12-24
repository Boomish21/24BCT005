import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/core/formatters/formatters.dart';
import 'package:notifyloop/features/bookings/domain/payment_receipt.dart';
import 'package:notifyloop/features/bookings/presentation/booking_details_screen.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';

Booking _bookingWithPayments() {
  final now = DateTime.now();
  return Booking(
    id: 'BK-1042',
    eventTitle: 'Sharma Wedding Reception',
    customerName: 'Ananya & Rohit Sharma',
    eventDate: DateTime(now.year + 1, 1, 12),
    totalAmount: 250000,
    advanceAmount: 100000,
    payments: [
      BookingPayment(
        amount: 40000,
        date: DateTime(2026, 12, 1),
        notes: 'Cash',
      ),
      BookingPayment(
        amount: 60000,
        date: DateTime(2026, 12, 10),
        notes: 'UPI transfer',
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('buildPaymentReceiptText includes all required booking and payment fields', () {
    final booking = _bookingWithPayments();
    final payment = booking.payments.last;

    final receipt = buildPaymentReceiptText(booking: booking, payment: payment);

    expect(receipt, contains('Booking ID: BK-1042'));
    expect(receipt, contains('Client: Ananya & Rohit Sharma'));
    expect(receipt, contains('Event: Sharma Wedding Reception'));
    expect(receipt, contains('Payment date: ${formatEventDate(payment.date)}'));
    expect(receipt, contains('Amount paid: ${formatMoney(60000)}'));
    expect(receipt, contains('Outstanding balance: ${formatMoney(150000)}'));
  });

  testWidgets('Copy Receipt button copies receipt text and shows snackbar', (
    tester,
  ) async {
    String? copiedText;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>;
            copiedText = args['text'] as String?;
          }
          return null;
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, null);
    });

    final booking = _bookingWithPayments();
    final repository = InMemoryBookingRepository(initialBookings: [booking]);

    await tester.pumpWidget(NotifyloopApp(repository: repository));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.event_note_outlined));
    await tester.pumpAndSettle();

    final card = find.text('Sharma Wedding Reception');
    await tester.ensureVisible(card);
    await tester.tap(card);
    await tester.pumpAndSettle();

    // Newest payment is shown at index 0 (60,000 on 10 Dec 2026).
    final copyButton = find.byKey(BookingDetailsScreen.copyReceiptButtonKey(0));
    await tester.ensureVisible(copyButton);
    await tester.pumpAndSettle();
    expect(find.text('Copy Receipt'), findsNWidgets(2));

    await tester.tap(copyButton);
    await tester.pumpAndSettle();

    expect(find.text('Receipt copied.'), findsOneWidget);
    expect(copiedText, isNotNull);
    expect(copiedText, contains('Booking ID: BK-1042'));
    expect(copiedText, contains('Client: Ananya & Rohit Sharma'));
    expect(copiedText, contains('Event: Sharma Wedding Reception'));
    expect(
      copiedText,
      contains('Payment date: ${formatEventDate(DateTime(2026, 12, 10))}'),
    );
    expect(copiedText, contains('Amount paid: ${formatMoney(60000)}'));
    expect(
      copiedText,
      contains('Outstanding balance: ${formatMoney(150000)}'),
    );
  });
}
