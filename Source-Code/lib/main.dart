import 'package:material_ui/material_ui.dart';

import 'app.dart';
import 'features/dashboard/data/local_booking_repository.dart';
import 'features/settings/application/theme_controller.dart';
import 'features/settings/data/theme_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Bookings and theme preference persist locally across launches. The first
  // launch seeds sample bookings once; after that the stored list is always
  // used.
  final repository = await LocalBookingRepository.open();
  final themeRepository = await LocalThemeRepository.open();
  final themeController = await ThemeController.load(themeRepository);

  runApp(
    NotifyloopApp(
      repository: repository,
      themeController: themeController,
    ),
  );
}
