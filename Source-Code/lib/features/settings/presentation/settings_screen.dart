import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/notifyloop_app_bar.dart';
import '../../dashboard/data/booking_repository.dart';
import '../application/theme_controller.dart';
import '../data/booking_export_service.dart';
import '../domain/booking_csv_exporter.dart';

/// App settings screen, including Appearance theme selection and booking CSV
/// export.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.themeController,
    this.bookingRepository,
    this.exportService,
  });

  final ThemeController themeController;
  final BookingRepository? bookingRepository;
  final BookingExportService? exportService;

  static const systemOptionKey = Key('settings-theme-system');
  static const lightOptionKey = Key('settings-theme-light');
  static const darkOptionKey = Key('settings-theme-dark');
  static const exportBookingsButtonKey = Key('settings-export-bookings');

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isExporting = false;

  Future<void> _exportBookings() async {
    final repository = widget.bookingRepository;
    if (repository == null || _isExporting) return;

    setState(() => _isExporting = true);
    try {
      final bookings = await repository.fetchBookings();
      if (!mounted) return;
      if (bookings.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No bookings to export yet.')),
        );
        return;
      }

      final csv = buildBookingsCsv(bookings);
      final fileName = bookingsExportFileName();
      final service = widget.exportService ?? const ShareBookingExportService();
      await service.exportCsv(fileName: fileName, csvContent: csv);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't export your bookings. Please try again."),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final themeController = widget.themeController;

    return Scaffold(
      appBar: const NotifyloopAppBar(),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Settings',
                    style: textStyles.headlineMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Choose how Notifyloop looks on your device.',
                    style: textStyles.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.4,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ListenableBuilder(
                    listenable: themeController,
                    builder: (context, _) {
                      final selected = themeController.themeMode;
                      return AppCard(
                        padding: const EdgeInsets.all(18),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Text(
                              'Appearance',
                              style: textStyles.titleMedium?.copyWith(
                                color: colors.onSurface,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Select a theme mode for the app.',
                              style: textStyles.bodySmall?.copyWith(
                                color: colors.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _ThemeOptionTile(
                              optionKey: SettingsScreen.systemOptionKey,
                              icon: Icons.brightness_auto_rounded,
                              title: 'System',
                              subtitle: 'Follow your device setting',
                              selected: selected == ThemeMode.system,
                              onTap: () => themeController.setThemeMode(
                                ThemeMode.system,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _ThemeOptionTile(
                              optionKey: SettingsScreen.lightOptionKey,
                              icon: Icons.light_mode_rounded,
                              title: 'Light',
                              subtitle: 'Always use light colors',
                              selected: selected == ThemeMode.light,
                              onTap: () => themeController.setThemeMode(
                                ThemeMode.light,
                              ),
                            ),
                            const SizedBox(height: 10),
                            _ThemeOptionTile(
                              optionKey: SettingsScreen.darkOptionKey,
                              icon: Icons.dark_mode_rounded,
                              title: 'Dark',
                              subtitle: 'Always use dark colors',
                              selected: selected == ThemeMode.dark,
                              onTap: () =>
                                  themeController.setThemeMode(ThemeMode.dark),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  if (widget.bookingRepository != null) ...[
                    const SizedBox(height: 16),
                    AppCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Data',
                            style: textStyles.titleMedium?.copyWith(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Save or share a spreadsheet copy of your '
                            'bookings.',
                            style: textStyles.bodySmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 14),
                          FilledButton.tonalIcon(
                            key: SettingsScreen.exportBookingsButtonKey,
                            onPressed: _isExporting ? null : _exportBookings,
                            icon: _isExporting
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.file_download_outlined),
                            label: Text(
                              _isExporting
                                  ? 'Exporting...'
                                  : 'Export Bookings',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ThemeOptionTile extends StatelessWidget {
  const _ThemeOptionTile({
    required this.optionKey,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final Key optionKey;
  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final palette = context.palette;
    final textStyles = context.textStyles;

    return Semantics(
      button: true,
      selected: selected,
      label: title,
      child: Material(
        color: selected ? colors.primaryContainer : palette.pageBackground,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: optionKey,
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: selected ? colors.primary : palette.cardBorder,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: selected
                      ? colors.onPrimaryContainer
                      : colors.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: textStyles.titleSmall?.copyWith(
                          color: selected
                              ? colors.onPrimaryContainer
                              : colors.onSurface,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: textStyles.bodySmall?.copyWith(
                          color: selected
                              ? colors.onPrimaryContainer.withValues(
                                  alpha: 0.85,
                                )
                              : colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  selected
                      ? Icons.radio_button_checked_rounded
                      : Icons.radio_button_off_rounded,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
