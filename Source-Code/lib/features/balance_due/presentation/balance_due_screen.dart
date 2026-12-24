import 'package:material_ui/material_ui.dart';

import '../../../core/formatters/formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/centered_message.dart';
import '../../../core/widgets/info_tag.dart';
import '../../../core/widgets/notifyloop_app_bar.dart';
import '../../bookings/presentation/booking_details_screen.dart';
import '../../dashboard/data/booking_repository.dart';
import '../../dashboard/domain/booking.dart';
import '../../dashboard/presentation/widgets/empty_state.dart';
import '../domain/balance_due_tracker.dart';

/// Tracks outstanding balances that are overdue, due today, or due within the
/// next seven days.
class BalanceDueScreen extends StatefulWidget {
  const BalanceDueScreen({super.key, required this.repository});

  final BookingRepository repository;

  /// Key for the card showing one [BalanceDueBucket].
  static Key groupKey(BalanceDueBucket bucket) =>
      Key('balance-due-group-${bucket.name}');

  /// Key for the tappable row of a booking with [bookingId].
  static Key bookingKey(String bookingId) =>
      Key('balance-due-booking-$bookingId');

  @override
  State<BalanceDueScreen> createState() => _BalanceDueScreenState();
}

class _BalanceDueScreenState extends State<BalanceDueScreen> {
  BalanceDueTracker? _tracker;
  Object? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBookings();
  }

  Future<void> _fetchBookings() async {
    try {
      final bookings = await widget.repository.fetchBookings();
      if (!mounted) return;
      setState(() {
        _tracker = BalanceDueTracker.fromBookings(bookings);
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
    await _fetchBookings();
  }

  Future<void> _openBookingDetails(Booking booking) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BookingDetailsScreen(
          repository: widget.repository,
          bookingId: booking.id,
        ),
      ),
    );
    if (!mounted) return;
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const NotifyloopAppBar(),
      body: SafeArea(top: false, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    final tracker = _tracker;
    if (_error != null || tracker == null) {
      final colors = context.colors;
      return CenteredMessage(
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          iconColor: colors.onErrorContainer,
          iconBackground: colors.errorContainer,
          title: "Couldn't load your due balances",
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

    if (tracker.isEmpty) {
      return const CenteredMessage(
        child: EmptyState(
          icon: Icons.task_alt_rounded,
          title: 'No balances to track',
          message:
              "You're all caught up. Bookings with overdue balances or a "
              'balance due in the next 7 days will appear here.',
        ),
      );
    }

    return _BalanceDueContent(
      tracker: tracker,
      onOpenBooking: _openBookingDetails,
    );
  }
}

class _BalanceDueContent extends StatelessWidget {
  const _BalanceDueContent({
    required this.tracker,
    required this.onOpenBooking,
  });

  final BalanceDueTracker tracker;
  final ValueChanged<Booking> onOpenBooking;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final groups = tracker.groups
        .where((group) => group.bookings.isNotEmpty)
        .toList(growable: false);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Balance due tracker',
                style: textStyles.headlineMedium?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Outstanding balances that are overdue, due today, or due '
                'within the next 7 days.',
                style: textStyles.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              _TrackerOverview(tracker: tracker),
              const SizedBox(height: 16),
              for (var index = 0; index < groups.length; index++) ...[
                if (index > 0) const SizedBox(height: 16),
                _BalanceDueGroupCard(
                  group: groups[index],
                  daysUntilDue: tracker.daysUntilDue,
                  onOpenBooking: onOpenBooking,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _TrackerOverview extends StatelessWidget {
  const _TrackerOverview({required this.tracker});

  final BalanceDueTracker tracker;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  Icons.notifications_active_rounded,
                  size: 24,
                  color: colors.onPrimaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Tracked outstanding',
                      style: textStyles.labelLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        formatMoney(tracker.totalOutstanding),
                        maxLines: 1,
                        style: textStyles.headlineSmall?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: colors.outlineVariant.withValues(alpha: 0.7),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (tracker.overdue.isNotEmpty)
                InfoTag(
                  icon: Icons.warning_amber_rounded,
                  label: '${tracker.overdue.length} overdue',
                  background: colors.errorContainer,
                  foreground: colors.onErrorContainer,
                ),
              if (tracker.dueToday.isNotEmpty)
                InfoTag(
                  icon: Icons.today_rounded,
                  label: '${tracker.dueToday.length} due today',
                  background: colors.primaryContainer,
                  foreground: colors.onPrimaryContainer,
                ),
              if (tracker.dueSoon.isNotEmpty)
                InfoTag(
                  icon: Icons.schedule_rounded,
                  label: '${tracker.dueSoon.length} due soon',
                  background: colors.tertiaryContainer,
                  foreground: colors.onTertiaryContainer,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BalanceDueGroupCard extends StatelessWidget {
  const _BalanceDueGroupCard({
    required this.group,
    required this.daysUntilDue,
    required this.onOpenBooking,
  });

  final BalanceDueGroup group;
  final int Function(Booking booking) daysUntilDue;
  final ValueChanged<Booking> onOpenBooking;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final style = _GroupStyle.of(context, group.bucket);
    final bookingCount = group.bookings.length;

    return AppCard(
      key: BalanceDueScreen.groupKey(group.bucket),
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 42,
                height: 42,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: style.container,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(style.icon, size: 22, color: style.onContainer),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      style.title,
                      style: textStyles.titleLarge?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      style.subtitle,
                      style: textStyles.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 118),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        formatMoney(group.totalOutstanding),
                        maxLines: 1,
                        style: textStyles.titleMedium?.copyWith(
                          color: style.accent,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '$bookingCount ${bookingCount == 1 ? 'booking' : 'bookings'}',
                      style: textStyles.labelSmall?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Divider(
            height: 1,
            color: colors.outlineVariant.withValues(alpha: 0.7),
          ),
          for (var index = 0; index < group.bookings.length; index++) ...[
            if (index > 0)
              Divider(
                height: 1,
                color: colors.outlineVariant.withValues(alpha: 0.45),
              ),
            _DueBookingRow(
              key: BalanceDueScreen.bookingKey(group.bookings[index].id),
              booking: group.bookings[index],
              daysUntilDue: daysUntilDue(group.bookings[index]),
              style: style,
              onTap: () => onOpenBooking(group.bookings[index]),
            ),
          ],
        ],
      ),
    );
  }
}

class _DueBookingRow extends StatelessWidget {
  const _DueBookingRow({
    super.key,
    required this.booking,
    required this.daysUntilDue,
    required this.style,
    required this.onTap,
  });

  final Booking booking;
  final int daysUntilDue;
  final _GroupStyle style;
  final VoidCallback onTap;

  String get _statusLabel {
    if (daysUntilDue < 0) {
      final daysOverdue = -daysUntilDue;
      return daysOverdue == 1
          ? 'Overdue by 1 day'
          : 'Overdue by $daysOverdue days';
    }
    if (daysUntilDue == 0) return 'Due today';
    if (daysUntilDue == 1) return 'Due tomorrow';
    return 'Due in $daysUntilDue days';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;

    return Semantics(
      button: true,
      label:
          'Open booking ${booking.eventTitle}, '
          '${formatMoney(booking.outstandingAmount)} outstanding',
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(
                        booking.eventTitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: textStyles.titleMedium?.copyWith(
                          color: colors.onSurface,
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 112),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Text(
                          formatMoney(booking.outstandingAmount),
                          maxLines: 1,
                          style: textStyles.titleMedium?.copyWith(
                            color: style.accent,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 20,
                      color: colors.onSurfaceVariant,
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  booking.customerName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textStyles.bodyMedium?.copyWith(
                    color: colors.onSurfaceVariant,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    InfoTag(
                      icon: Icons.event_available_rounded,
                      label: 'Due ${formatEventDate(booking.balanceDueDate)}',
                      background: colors.surfaceContainerHigh,
                      foreground: colors.onSurfaceVariant,
                    ),
                    InfoTag(
                      icon: style.icon,
                      label: _statusLabel,
                      background: style.container,
                      foreground: style.onContainer,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _GroupStyle {
  const _GroupStyle({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.container,
    required this.onContainer,
    required this.accent,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color container;
  final Color onContainer;
  final Color accent;

  static _GroupStyle of(BuildContext context, BalanceDueBucket bucket) {
    final colors = context.colors;
    return switch (bucket) {
      BalanceDueBucket.overdue => _GroupStyle(
        title: 'Overdue',
        subtitle: 'Past the balance due date',
        icon: Icons.warning_amber_rounded,
        container: colors.errorContainer,
        onContainer: colors.onErrorContainer,
        accent: colors.error,
      ),
      BalanceDueBucket.dueToday => _GroupStyle(
        title: 'Due Today',
        subtitle: 'Balance is due today',
        icon: Icons.today_rounded,
        container: colors.primaryContainer,
        onContainer: colors.onPrimaryContainer,
        accent: colors.primary,
      ),
      BalanceDueBucket.dueSoon => _GroupStyle(
        title: 'Due Soon',
        subtitle: 'Due within the next 7 days',
        icon: Icons.schedule_rounded,
        container: colors.tertiaryContainer,
        onContainer: colors.onTertiaryContainer,
        accent: colors.tertiary,
      ),
    };
  }
}
