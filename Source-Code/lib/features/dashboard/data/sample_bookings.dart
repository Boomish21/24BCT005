import '../domain/booking.dart';

/// Realistic preview data for the dashboard.
///
/// The app seeds these on the first launch and persists them locally. Dates
/// are generated relative to [today] so the preview events always stay
/// upcoming whenever the seed data is created.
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
      category: EventCategory.wedding,
    ),
    Booking(
      id: 'BK-1043',
      eventTitle: 'Iyer Sangeet Night',
      customerName: 'Kavya & Dev Iyer',
      eventDate: inDays(6),
      totalAmount: 180000,
      advanceAmount: 50000,
      category: EventCategory.wedding,
    ),
    Booking(
      id: 'BK-1044',
      eventTitle: 'TechNova Annual Summit',
      customerName: 'TechNova Solutions',
      eventDate: inDays(12),
      totalAmount: 400000,
      advanceAmount: 150000,
      category: EventCategory.corporate,
    ),
    Booking(
      id: 'BK-1045',
      eventTitle: 'Mehta Birthday Celebration',
      customerName: 'Priya Mehta',
      eventDate: inDays(21),
      totalAmount: 85000,
      advanceAmount: 30000,
      category: EventCategory.birthday,
    ),
    Booking(
      id: 'BK-1039',
      eventTitle: 'Kapoor Engagement Ceremony',
      customerName: 'Neha & Arjun Kapoor',
      eventDate: inDays(-9),
      totalAmount: 150000,
      advanceAmount: 150000,
      category: EventCategory.wedding,
    ),
  ];
}
