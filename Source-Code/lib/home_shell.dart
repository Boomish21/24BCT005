import 'package:material_ui/material_ui.dart';

import 'core/theme/app_theme.dart';
import 'features/balance_due/presentation/balance_due_screen.dart';
import 'features/bookings/presentation/bookings_screen.dart';
import 'features/calendar/presentation/calendar_screen.dart';
import 'features/clients/presentation/clients_screen.dart';
import 'features/dashboard/data/booking_repository.dart';
import 'features/dashboard/presentation/dashboard_screen.dart';
import 'features/settings/application/theme_controller.dart';
import 'features/settings/data/booking_backup_service.dart';
import 'features/settings/data/booking_export_service.dart';
import 'features/settings/presentation/settings_screen.dart';

/// Top-level shell that switches between Dashboard, Bookings, Clients,
/// Calendar and the balance due tracker.
class HomeShell extends StatefulWidget {
  const HomeShell({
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
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _selectedIndex = 0;

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    setState(() => _selectedIndex = index);
  }

  void _openSettings() {
    final controller = widget.themeController;
    if (controller == null) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SettingsScreen(
          themeController: controller,
          bookingRepository: widget.repository,
          exportService: widget.exportService,
          backupService: widget.backupService,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Only the active tab is built, so each visit reads the latest bookings
      // from the shared repository.
      body: switch (_selectedIndex) {
        0 => DashboardScreen(
          repository: widget.repository,
          onOpenCalendar: () => _selectTab(3),
          onOpenBalanceDue: () => _selectTab(4),
          onOpenSettings: widget.themeController == null ? null : _openSettings,
        ),
        1 => BookingsScreen(repository: widget.repository),
        2 => ClientsScreen(repository: widget.repository),
        3 => CalendarScreen(repository: widget.repository),
        _ => BalanceDueScreen(repository: widget.repository),
      },
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(top: BorderSide(color: context.palette.cardBorder)),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: _selectTab,
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.space_dashboard_outlined),
              selectedIcon: Icon(Icons.space_dashboard_rounded),
              label: 'Dashboard',
            ),
            NavigationDestination(
              icon: Icon(Icons.event_note_outlined),
              selectedIcon: Icon(Icons.event_note_rounded),
              label: 'Bookings',
            ),
            NavigationDestination(
              icon: Icon(Icons.people_alt_outlined),
              selectedIcon: Icon(Icons.people_alt_rounded),
              label: 'Clients',
            ),
            NavigationDestination(
              icon: Icon(Icons.calendar_month_outlined),
              selectedIcon: Icon(Icons.calendar_month_rounded),
              label: 'Calendar',
            ),
            NavigationDestination(
              icon: Icon(Icons.notifications_active_outlined),
              selectedIcon: Icon(Icons.notifications_active_rounded),
              label: 'Due tracker',
            ),
          ],
        ),
      ),
    );
  }
}
