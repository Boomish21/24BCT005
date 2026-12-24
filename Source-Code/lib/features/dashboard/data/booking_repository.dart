import '../domain/booking.dart';

/// Source of bookings for the dashboard.
///
/// Kept asynchronous so a database or API implementation can be dropped in
/// later without touching the presentation layer.
abstract interface class BookingRepository {
  Future<List<Booking>> fetchBookings();

  /// Replaces every stored booking with [bookings].
  Future<void> replaceAll(List<Booking> bookings);
}

/// In-memory repository used for the first milestone.
class InMemoryBookingRepository implements BookingRepository {
  InMemoryBookingRepository({List<Booking> initialBookings = const []})
    : _bookings = List.of(initialBookings);

  List<Booking> _bookings;

  @override
  Future<List<Booking>> fetchBookings() async => List.unmodifiable(_bookings);

  @override
  Future<void> replaceAll(List<Booking> bookings) async {
    _bookings = List.of(bookings);
  }
}
