import '../../dashboard/domain/booking.dart';

/// Filters [bookings] using [query] against the client name, event name and
/// booking id.
///
/// Matching is case-insensitive and ignores leading/trailing whitespace.
/// Results keep the same order as [bookings]. An empty or whitespace-only
/// query returns every booking in its existing order.
List<Booking> searchBookings(Iterable<Booking> bookings, String query) {
  final needle = query.trim().toLowerCase();
  if (needle.isEmpty) return List<Booking>.unmodifiable(bookings);

  return List<Booking>.unmodifiable(
    bookings.where(
      (booking) =>
          booking.customerName.toLowerCase().contains(needle) ||
          booking.eventTitle.toLowerCase().contains(needle) ||
          booking.id.toLowerCase().contains(needle),
    ),
  );
}
