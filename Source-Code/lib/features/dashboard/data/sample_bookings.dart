import '../domain/booking.dart';

/// Realistic preview data for the dashboard.
///
/// Booking creation is not part of this milestone yet, so the app ships with
/// these sample bookings. Dates are generated relative to [today] so the
/// upcoming events always stay upcoming whenever the app is opened.
List<Booking> sampleBookings({DateTime? today}) {
  final base = today ?? DateTime.now();
  DateTime inDays(int days) => DateTime(base.year, base.month, base.day + days);

  return [
    Booking(
      id: 'BK-1042',
      eventTitle: 'Sharma Wedding Reception',
      customerName: 'Ananya & Rohit Sharma',
      eventDate: inDays(5),
      totalAmount: 250000,
      advanceAmount: 75000,
    ),
    Booking(
      id: 'BK-1043',
      eventTitle: 'Iyer Sangeet Night',
      customerName: 'Kavya & Dev Iyer',
      eventDate: inDays(6),
      totalAmount: 180000,
      advanceAmount: 50000,
    ),
    Booking(
      id: 'BK-1044',
      eventTitle: 'TechNova Annual Summit',
      customerName: 'TechNova Solutions',
      eventDate: inDays(12),
      totalAmount: 400000,
      advanceAmount: 150000,
    ),
    Booking(
      id: 'BK-1045',
      eventTitle: 'Mehta Birthday Celebration',
      customerName: 'Priya Mehta',
      eventDate: inDays(21),
      totalAmount: 85000,
      advanceAmount: 30000,
    ),
    Booking(
      id: 'BK-1039',
      eventTitle: 'Kapoor Engagement Ceremony',
      customerName: 'Neha & Arjun Kapoor',
      eventDate: inDays(-9),
      totalAmount: 150000,
      advanceAmount: 150000,
    ),
  ];
}
