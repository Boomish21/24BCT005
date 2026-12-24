import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/dashboard/data/booking_repository.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';

/// Root widget for Notifyloop.
class NotifyloopApp extends StatelessWidget {
  const NotifyloopApp({super.key, required this.repository});

  final BookingRepository repository;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Notifyloop',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: DashboardScreen(repository: repository),
    );
  }
}
