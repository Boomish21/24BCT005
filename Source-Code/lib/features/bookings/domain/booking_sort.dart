import '../../dashboard/domain/booking.dart';
import 'booking_list_order.dart';

/// Sort choices available on the Bookings list.
enum BookingSortOption {
  /// Upcoming events soonest first, then past events most recent first.
  defaultOrder('Default order'),

  /// Earliest event date first.
  eventDate('Event date'),

  /// Earliest balance due date first, falling back to the event date.
  balanceDueDate('Balance due date'),

  /// Largest outstanding balance first.
  highestOutstanding('Highest outstanding balance'),

  /// Smallest outstanding balance first.
  lowestOutstanding('Lowest outstanding balance');

  const BookingSortOption(this.label);

  /// User-facing label for the sort option.
  final String label;
}

/// Sorts [bookings] using [option], preserving every booking.
///
/// Dates are compared by calendar day so the time of day never affects the
/// order. Ties are ordered by event name and then booking id.
List<Booking> sortBookings(
  Iterable<Booking> bookings, {
  BookingSortOption option = BookingSortOption.defaultOrder,
  DateTime? today,
}) {
  if (option == BookingSortOption.defaultOrder) {
    return List<Booking>.unmodifiable(
      sortBookingsForList(bookings, today: today),
    );
  }

  final sorted = List<Booking>.of(bookings);
  sorted.sort((a, b) {
    final primary = switch (option) {
      BookingSortOption.defaultOrder => 0,
      BookingSortOption.eventDate => _compareCalendarDays(
        a.eventDate,
        b.eventDate,
      ),
      BookingSortOption.balanceDueDate => _compareCalendarDays(
        a.balanceDueDate,
        b.balanceDueDate,
      ),
      BookingSortOption.highestOutstanding => b.outstandingAmount.compareTo(
        a.outstandingAmount,
      ),
      BookingSortOption.lowestOutstanding => a.outstandingAmount.compareTo(
        b.outstandingAmount,
      ),
    };
    if (primary != 0) return primary;
    return _compareBookings(a, b);
  });
  return List<Booking>.unmodifiable(sorted);
}

int _compareCalendarDays(DateTime a, DateTime b) {
  final dayA = DateTime(a.year, a.month, a.day);
  final dayB = DateTime(b.year, b.month, b.day);
  return dayA.compareTo(dayB);
}

int _compareBookings(Booking a, Booking b) {
  final byTitle = a.eventTitle.toLowerCase().compareTo(
    b.eventTitle.toLowerCase(),
  );
  if (byTitle != 0) return byTitle;
  return a.id.compareTo(b.id);
}
