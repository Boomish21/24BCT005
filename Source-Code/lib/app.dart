import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/dashboard/data/booking_repository.dart';
import 'features/settings/application/theme_controller.dart';
import 'features/settings/data/booking_backup_service.dart';
import 'features/settings/data/booking_export_service.dart';
import 'features/settings/data/theme_repository.dart';
import 'home_shell.dart';

/// Root widget for Notifyloop.
class NotifyloopApp extends StatefulWidget {
  const NotifyloopApp({
    super.key,
    required this.repository,
    this.themeController,
    this.exportService,
    this.backupService,
  });

  final BookingRepository repository;
  final ThemeController? themeController;
  final BookingExportService? exportService;
  final BookingBackupService? backupService;

  @override
  State<NotifyloopApp> createState() => _NotifyloopAppState();
}

class _NotifyloopAppState extends State<NotifyloopApp> {
  ThemeController? _ownedController;

  ThemeController get _controller =>
      widget.themeController ??
      (_ownedController ??= ThemeController(
        repository: InMemoryThemeRepository(),
      ));

  @override
  void dispose() {
    _ownedController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'Notifyloop',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: controller.themeMode,
          home: HomeShell(
            repository: widget.repository,
            themeController: controller,
            exportService: widget.exportService,
            backupService: widget.backupService,
          ),
        );
      },
    );
  }
}
