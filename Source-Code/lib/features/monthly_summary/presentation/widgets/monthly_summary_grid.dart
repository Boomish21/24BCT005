import 'package:material_ui/material_ui.dart';

import '../../../../core/formatters/formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../dashboard/presentation/widgets/stat_card.dart';
import '../../domain/monthly_business_summary.dart';

/// Two-by-two grid with one month's business totals.
class MonthlySummaryGrid extends StatelessWidget {
  const MonthlySummaryGrid({super.key, required this.summary});

  final MonthlyBusinessSummary summary;

  static const totalBookingsKey = Key('monthly-summary-total-bookings');
  static const totalBookingValueKey = Key(
    'monthly-summary-total-booking-value',
  );
  static const totalAmountPaidKey = Key('monthly-summary-total-amount-paid');
  static const totalOutstandingBalanceKey = Key(
    'monthly-summary-total-outstanding-balance',
  );

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final monthName = formatMonthYear(summary.month);
    final bookingCount = summary.totalBookings;

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: StatCard(
                  key: totalBookingsKey,
                  icon: Icons.event_note_rounded,
                  iconColor: colors.primary,
                  iconBackground: colors.primaryContainer,
                  label: 'Total bookings',
                  value: '$bookingCount',
                  caption:
                      '$bookingCount ${bookingCount == 1 ? 'event' : 'events'} '
                      'in $monthName',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  key: totalBookingValueKey,
                  icon: Icons.request_quote_rounded,
                  iconColor: colors.onPrimary,
                  iconBackground: colors.primary,
                  label: 'Total booking value',
                  value: formatMoney(summary.totalBookingValue),
                  caption: 'Agreed value of $monthName events',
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
                  key: totalAmountPaidKey,
                  icon: Icons.payments_rounded,
                  iconColor: colors.secondary,
                  iconBackground: colors.secondaryContainer,
                  label: 'Total amount paid',
                  value: formatMoney(summary.totalAmountPaid),
                  caption: 'Advances and payments collected',
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: StatCard(
                  key: totalOutstandingBalanceKey,
                  icon: Icons.pending_actions_rounded,
                  iconColor: colors.tertiary,
                  iconBackground: colors.tertiaryContainer,
                  label: 'Total outstanding balance',
                  value: formatMoney(summary.totalOutstandingBalance),
                  caption: summary.hasOutstandingBalance
                      ? 'Still to be collected'
                      : 'All payments settled',
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
