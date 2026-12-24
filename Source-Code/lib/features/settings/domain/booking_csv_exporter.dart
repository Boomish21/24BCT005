import '../../dashboard/domain/booking.dart';

/// Header row for exported booking CSV files.
const List<String> bookingCsvHeaders = [
  'Booking ID',
  'Client Name',
  'Event Name',
  'Event Date',
  'Total Amount',
  'Amount Paid',
  'Outstanding Balance',
  'Due Date',
];

/// Builds an RFC 4180 CSV string containing the given [bookings].
String buildBookingsCsv(Iterable<Booking> bookings) {
  final buffer = StringBuffer()..write(_encodeRow(bookingCsvHeaders));
  for (final booking in bookings) {
    buffer
      ..write('\r\n')
      ..write(
        _encodeRow([
          booking.id,
          booking.customerName,
          booking.eventTitle,
          _formatIsoDate(booking.eventDate),
          '${booking.totalAmount}',
          '${booking.advanceAmount}',
          '${booking.outstandingAmount}',
          _formatIsoDate(booking.balanceDueDate),
        ]),
      );
  }
  return buffer.toString();
}

/// Returns a descriptive filename for a bookings CSV export.
String bookingsExportFileName([DateTime? now]) {
  final date = _formatIsoDate(now ?? DateTime.now());
  return 'notifyloop_bookings_$date.csv';
}

String _formatIsoDate(DateTime date) {
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return '$year-$month-$day';
}

String _encodeRow(List<String> cells) => cells.map(_escapeCell).join(',');

String _escapeCell(String value) {
  final needsQuotes =
      value.contains(',') ||
      value.contains('"') ||
      value.contains('\n') ||
      value.contains('\r');
  if (!needsQuotes) return value;
  final escaped = value.replaceAll('"', '""');
  return '"$escaped"';
}
