import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/centered_message.dart';
import '../../../core/widgets/notifyloop_app_bar.dart';
import '../data/booking_repository.dart';
import '../data/sample_bookings.dart';
import '../domain/booking.dart';
import '../../balance_due/presentation/balance_due_screen.dart';
import '../../bookings/presentation/booking_form_screen.dart';
import '../../calendar/presentation/calendar_screen.dart';
import '../../monthly_summary/presentation/monthly_summary_screen.dart';
import '../domain/dashboard_summary.dart';
import 'widgets/clear_bookings_menu.dart';
import 'widgets/empty_state.dart';
import 'widgets/quick_actions_section.dart';
import 'widgets/summary_grid.dart';
import 'widgets/upcoming_events_section.dart';

/// Home dashboard for event service providers.
///
/// Shows total bookings, advances received, outstanding balances and upcoming
/// events, with dedicated empty states when there is nothing to show.
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({
    super.key,
    required this.repository,
    this.onOpenCalendar,
    this.onOpenBalanceDue,
    this.onOpenSettings,
  });

  final BookingRepository repository;
  final VoidCallback? onOpenCalendar;
  final VoidCallback? onOpenBalanceDue;
  final VoidCallback? onOpenSettings;

  static const monthlySummaryButtonKey = Key('dashboard-monthly-summary');
  static const settingsButtonKey = Key('dashboard-settings');
  static const quickActionNewBookingKey = Key('quick-action-new-booking');
  static const quickActionCalendarKey = Key('quick-action-calendar');
  static const quickActionBalanceDueKey = Key('quick-action-balance-due');

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  DashboardSummary? _summary;
  Object? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchSummary();
  }

  Future<void> _fetchSummary() async {
    try {
      final bookings = await widget.repository.fetchBookings();
      if (!mounted) return;
      setState(() {
        _summary = DashboardSummary.fromBookings(bookings);
        _error = null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  Future<void> _reload() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    await _fetchSummary();
  }

  Future<void> _replaceBookings(List<Booking> bookings) async {
    try {
      await widget.repository.replaceAll(bookings);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't update your bookings. Please try again."),
        ),
      );
      return;
    }
    if (!mounted) return;
    await _reload();
  }

  Future<void> _openBookingForm() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BookingFormScreen(repository: widget.repository),
      ),
    );
    if (!mounted || saved != true) return;
    await _reload();
  }

  Future<void> _openMonthlySummary() async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => MonthlySummaryScreen(repository: widget.repository),
      ),
    );
  }

  Future<void> _openCalendar() async {
    final callback = widget.onOpenCalendar;
    if (callback != null) {
      callback();
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CalendarScreen(repository: widget.repository),
      ),
    );
  }

  Future<void> _openBalanceDue() async {
    final callback = widget.onOpenBalanceDue;
    if (callback != null) {
      callback();
      return;
    }
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BalanceDueScreen(repository: widget.repository),
      ),
    );
  }

  Future<void> _confirmClearBookings() async {
    final colors = context.colors;
    final shouldClear = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: const Text('Clear all bookings?'),
        content: const Text(
          'This removes every booking from the dashboard and bookings list. '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Clear bookings'),
          ),
        ],
      ),
    );
    if (!mounted || shouldClear != true) return;
    await _replaceBookings(const []);
  }

  @override
  Widget build(BuildContext context) {
    final summary = _summary;
    final canClear = !_isLoading && summary != null && summary.hasBookings;

    return Scaffold(
      appBar: NotifyloopAppBar(
        actions: [
          if (widget.onOpenSettings != null)
            IconButton(
              key: DashboardScreen.settingsButtonKey,
              tooltip: 'Settings',
              onPressed: widget.onOpenSettings,
              icon: const Icon(Icons.settings_outlined),
            ),
          if (canClear)
            ClearBookingsMenu(onClearBookings: _confirmClearBookings),
        ],
      ),
      body: SafeArea(top: false, child: _buildBody(summary)),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'new-booking-dashboard',
        onPressed: _openBookingForm,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New booking'),
      ),
    );
  }

  Widget _buildBody(DashboardSummary? summary) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null || summary == null) {
      final colors = context.colors;
      return CenteredMessage(
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          iconColor: colors.onErrorContainer,
          iconBackground: colors.errorContainer,
          title: "Couldn't load your dashboard",
          message:
              'Something went wrong while fetching your bookings. '
              'Please try again.',
          action: FilledButton.icon(
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ),
      );
    }

    if (!summary.hasBookings) {
      return CenteredMessage(
        child: EmptyState(
          icon: Icons.event_available_rounded,
          title: 'No bookings yet',
          message:
              'Once you add your first booking, your totals, advances '
              'received, outstanding balances and upcoming events will '
              'appear here.',
          action: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              FilledButton.icon(
                onPressed: () => _replaceBookings(sampleBookings()),
                icon: const Icon(Icons.auto_awesome_rounded),
                label: const Text('Load sample data'),
              ),
              const SizedBox(height: 10),
              OutlinedButton.icon(
                key: DashboardScreen.monthlySummaryButtonKey,
                onPressed: _openMonthlySummary,
                icon: const Icon(Icons.bar_chart_rounded),
                label: const Text('Monthly summary'),
              ),
            ],
          ),
        ),
      );
    }

    return _DashboardContent(
      summary: summary,
      onNewBooking: _openBookingForm,
      onOpenCalendar: _openCalendar,
      onOpenBalanceDue: _openBalanceDue,
      onOpenMonthlySummary: _openMonthlySummary,
    );
  }
}

class _DashboardContent extends StatelessWidget {
  const _DashboardContent({
    required this.summary,
    required this.onNewBooking,
    required this.onOpenCalendar,
    required this.onOpenBalanceDue,
    required this.onOpenMonthlySummary,
  });

  final DashboardSummary summary;
  final VoidCallback onNewBooking;
  final VoidCallback onOpenCalendar;
  final VoidCallback onOpenBalanceDue;
  final VoidCallback onOpenMonthlySummary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Dashboard',
                style: textStyles.headlineMedium?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'A quick look at your bookings, payments and upcoming events.',
                style: textStyles.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              SummaryGrid(summary: summary),
              const SizedBox(height: 24),
              QuickActionsSection(
                onNewBooking: onNewBooking,
                onOpenCalendar: onOpenCalendar,
                onOpenBalanceDue: onOpenBalanceDue,
                newBookingKey: DashboardScreen.quickActionNewBookingKey,
                calendarKey: DashboardScreen.quickActionCalendarKey,
                balanceDueKey: DashboardScreen.quickActionBalanceDueKey,
              ),
              const SizedBox(height: 16),
              FilledButton.tonal(
                key: DashboardScreen.monthlySummaryButtonKey,
                onPressed: onOpenMonthlySummary,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 56),
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.bar_chart_rounded, size: 22),
                    SizedBox(width: 12),
                    Expanded(child: Text('Monthly summary')),
                    Icon(Icons.chevron_right_rounded, size: 22),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              UpcomingEventsSection(events: summary.upcomingEvents),
            ],
          ),
        ),
      ),
    );
  }
}
