import 'package:material_ui/material_ui.dart';

import '../../../../core/formatters/formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/dashboard_summary.dart';
import 'stat_card.dart';

/// Two-by-two grid with the dashboard's four headline metrics.
class SummaryGrid extends StatelessWidget {
  const SummaryGrid({super.key, required this.summary});

  final DashboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.event_note_rounded,
                  iconColor: colors.primary,
                  iconBackground: colors.primaryContainer,
                  label: 'Total bookings',
                  value: '${summary.totalBookings}',
                  caption: 'Bookings on record',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  icon: Icons.payments_rounded,
                  iconColor: colors.secondary,
                  iconBackground: colors.secondaryContainer,
                  label: 'Advances received',
                  value: formatMoney(summary.totalAdvancesReceived),
                  caption: 'Collected from clients',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatCard(
                  icon: Icons.receipt_long_rounded,
                  iconColor: colors.tertiary,
                  iconBackground: colors.tertiaryContainer,
                  label: 'Outstanding balances',
                  value: formatMoney(summary.totalOutstandingBalance),
                  caption: summary.hasOutstandingBalance
                      ? 'Still to be collected'
                      : 'All payments settled',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  icon: Icons.calendar_month_rounded,
                  iconColor: colors.onPrimary,
                  iconBackground: colors.primary,
                  label: 'Upcoming events',
                  value: '${summary.upcomingEvents.length}',
                  caption: summary.hasUpcomingEvents
                      ? 'Scheduled from today'
                      : 'Nothing on the calendar',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
