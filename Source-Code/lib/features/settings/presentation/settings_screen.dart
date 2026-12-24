import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/notifyloop_app_bar.dart';
import '../../dashboard/data/booking_repository.dart';
import '../application/theme_controller.dart';
import '../data/booking_backup_service.dart';
import '../data/booking_export_service.dart';
import '../domain/booking_backup.dart';
import '../domain/booking_csv_exporter.dart';

/// App settings screen, including Appearance theme selection, CSV export, and
/// local JSON backup and restore.
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({
    super.key,
    required this.themeController,
    this.bookingRepository,
    this.exportService,
    this.backupService,
  });

  final ThemeController themeController;
  final BookingRepository? bookingRepository;
  final BookingExportService? exportService;
  final BookingBackupService? backupService;

  static const systemOptionKey = Key('settings-theme-system');
  static const lightOptionKey = Key('settings-theme-light');
  static const darkOptionKey = Key('settings-theme-dark');
  static const exportBookingsButtonKey = Key('settings-export-bookings');
  static const backupBookingsButtonKey = Key('settings-backup-bookings');
  static const restoreBackupButtonKey = Key('settings-restore-backup');

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _isExporting = false;
  bool _isBackingUp = false;
  bool _isRestoring = false;

  bool get _isBusy => _isExporting || _isBackingUp || _isRestoring;

  Future<void> _exportBookings() async {
    final repository = widget.bookingRepository;
    if (repository == null || _isBusy) return;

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

  Future<void> _backupBookings() async {
    final repository = widget.bookingRepository;
    if (repository == null || _isBusy) return;

    setState(() => _isBackingUp = true);
    try {
      final bookings = await repository.fetchBookings();
      if (!mounted) return;
      final jsonContent = buildBookingsBackupJson(bookings);
      final fileName = bookingsBackupFileName();
      final service = widget.backupService ?? const LocalBookingBackupService();
      await service.exportBackup(fileName: fileName, jsonContent: jsonContent);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't create backup. Please try again."),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isBackingUp = false);
      }
    }
  }

  Future<void> _restoreBackup() async {
    final repository = widget.bookingRepository;
    if (repository == null || _isBusy) return;

    try {
      final service = widget.backupService ?? const LocalBookingBackupService();
      final raw = await service.pickBackupJson();
      if (!mounted || raw == null) return;

      final restored = parseBookingsBackupJson(raw);
      final countLabel = restored.length == 1
          ? '1 booking'
          : '${restored.length} bookings';
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          icon: const Icon(Icons.restore_rounded),
          title: const Text('Replace existing bookings?'),
          content: Text(
            'This will replace your current bookings with $countLabel from '
            'the backup file. This action cannot be undone.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              child: const Text('Restore'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;

      setState(() => _isRestoring = true);
      await repository.replaceAll(restored);
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Restored $countLabel.')));
    } on FormatException catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(error.message)));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't restore backup. Please try again."),
        ),
      );
    } finally {
      if (mounted && _isRestoring) {
        setState(() => _isRestoring = false);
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
                            onPressed: _isBusy ? null : _exportBookings,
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
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            key: SettingsScreen.backupBookingsButtonKey,
                            onPressed: _isBusy ? null : _backupBookings,
                            icon: _isBackingUp
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.save_alt_rounded),
                            label: Text(
                              _isBackingUp
                                  ? 'Creating backup...'
                                  : 'Backup Bookings',
                            ),
                          ),
                          const SizedBox(height: 10),
                          OutlinedButton.icon(
                            key: SettingsScreen.restoreBackupButtonKey,
                            onPressed: _isBusy ? null : _restoreBackup,
                            icon: _isRestoring
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                : const Icon(Icons.restore_rounded),
                            label: Text(
                              _isRestoring ? 'Restoring...' : 'Restore Backup',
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
