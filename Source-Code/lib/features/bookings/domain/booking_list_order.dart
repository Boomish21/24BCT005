import '../../dashboard/domain/booking.dart';

/// Orders bookings for the Bookings list: upcoming events soonest first,
/// followed by past events most recent first.
///
/// Dates are compared by calendar day so the time of day never affects the
/// order or which bucket a booking falls into.
List<Booking> sortBookingsForList(
  Iterable<Booking> bookings, {
  DateTime? today,
}) {
  final reference = today ?? DateTime.now();
  final todayDate = DateTime(reference.year, reference.month, reference.day);
  final upcoming = <Booking>[];
  final past = <Booking>[];

  for (final booking in bookings) {
    final eventDay = DateTime(
      booking.eventDate.year,
      booking.eventDate.month,
      booking.eventDate.day,
    );
    if (eventDay.isBefore(todayDate)) {
      past.add(booking);
    } else {
      upcoming.add(booking);
    }
  }

  upcoming.sort((a, b) => a.eventDate.compareTo(b.eventDate));
  past.sort((a, b) => b.eventDate.compareTo(a.eventDate));
  return [...upcoming, ...past];
}
