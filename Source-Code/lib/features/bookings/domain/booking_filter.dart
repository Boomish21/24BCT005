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
