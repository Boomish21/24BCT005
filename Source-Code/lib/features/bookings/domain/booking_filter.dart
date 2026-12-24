import '../../dashboard/domain/booking.dart';

/// Payment status choices used to filter the Bookings list.
enum BookingPaymentFilter {
  /// Show bookings with every payment status.
  all('All'),

  /// Show bookings with no payment received yet.
  unpaid('Unpaid', PaymentStatus.unpaid),

  /// Show bookings with some payment received and a balance still due.
  advancePaid('Advance Paid', PaymentStatus.partiallyPaid),

  /// Show bookings whose total amount has been collected.
  paidInFull('Paid in Full', PaymentStatus.paid);

  const BookingPaymentFilter(this.label, [this.paymentStatus]);

  /// User-facing label for the filter.
  final String label;

  /// Status matched by this filter, or null when every status is included.
  final PaymentStatus? paymentStatus;

  /// Whether [booking] belongs in this payment status filter.
  bool matches(Booking booking) =>
      paymentStatus == null || booking.paymentStatus == paymentStatus;
}

/// Filters [bookings] by their derived payment status.
///
/// Results keep the same order as [bookings]. [BookingPaymentFilter.all]
/// returns every booking in its existing order.
List<Booking> filterBookingsByPaymentStatus(
  Iterable<Booking> bookings,
  BookingPaymentFilter filter,
) {
  if (filter == BookingPaymentFilter.all) {
    return List<Booking>.unmodifiable(bookings);
  }
  return List<Booking>.unmodifiable(bookings.where(filter.matches));
}

/// Filters [bookings] to those whose event date falls within [startDate] and
/// [endDate] inclusive (comparing calendar dates only).
///
/// If either bound is null, that side is left unbounded.
List<Booking> filterBookingsByDateRange(
  Iterable<Booking> bookings, {
  DateTime? startDate,
  DateTime? endDate,
}) {
  if (startDate == null && endDate == null) {
    return List<Booking>.unmodifiable(bookings);
  }
  final start = startDate == null
      ? null
      : DateTime(startDate.year, startDate.month, startDate.day);
  final end = endDate == null
      ? null
      : DateTime(endDate.year, endDate.month, endDate.day);
  return List<Booking>.unmodifiable(
    bookings.where((booking) {
      final date = DateTime(
        booking.eventDate.year,
        booking.eventDate.month,
        booking.eventDate.day,
      );
      if (start != null && date.isBefore(start)) return false;
      if (end != null && date.isAfter(end)) return false;
      return true;
    }),
  );
}
