import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'features/dashboard/data/booking_repository.dart';
import 'features/dashboard/data/sample_bookings.dart';

void main() {
  // Booking creation is not built yet, so the first run is seeded with
  // sample bookings. Clearing them from the dashboard shows the empty state.
  runApp(
    NotifyloopApp(
      repository: InMemoryBookingRepository(initialBookings: sampleBookings()),
    ),
  );
}
