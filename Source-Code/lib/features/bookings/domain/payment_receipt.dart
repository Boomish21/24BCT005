import '../../../core/formatters/formatters.dart';
import '../../dashboard/domain/booking.dart';

/// Generates a plain-text payment receipt for a recorded [payment] on
/// [booking].
String buildPaymentReceiptText({
  required Booking booking,
  required BookingPayment payment,
}) {
  final buffer = StringBuffer()
    ..writeln('Notifyloop Payment Receipt')
    ..writeln('--------------------------')
    ..writeln('Booking ID: ${booking.id}')
    ..writeln('Client: ${booking.customerName}')
    ..writeln('Event: ${booking.eventTitle}')
    ..writeln('Payment date: ${formatEventDate(payment.date)}')
    ..writeln('Amount paid: ${formatMoney(payment.amount)}')
    ..write('Outstanding balance: ${formatMoney(booking.outstandingAmount)}');
  return buffer.toString();
}
