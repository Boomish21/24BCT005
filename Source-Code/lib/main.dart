import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'features/dashboard/data/local_booking_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Bookings persist locally across launches. The first launch seeds sample
  // bookings once; after that the stored list is always used.
  final repository = await LocalBookingRepository.open();

  runApp(NotifyloopApp(repository: repository));
}
