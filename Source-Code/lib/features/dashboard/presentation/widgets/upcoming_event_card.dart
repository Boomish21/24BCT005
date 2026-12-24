import 'package:material_ui/material_ui.dart';

import '../../../../core/formatters/formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../domain/booking.dart';

/// Card describing one upcoming event and what is still owed for it.
class UpcomingEventCard extends StatelessWidget {
  const UpcomingEventCard({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final countdown = formatCountdown(daysUntil(booking.eventDate));

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _DateTile(date: booking.eventDate),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  booking.eventTitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textStyles.titleMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  booking.customerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: textStyles.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    _InfoTag(
                      icon: Icons.event_rounded,
                      label: formatEventDate(booking.eventDate),
                      background: colors.surfaceContainerHigh,
                      foreground: colors.onSurfaceVariant,
                    ),
                    _InfoTag(
                      icon: Icons.schedule_rounded,
                      label: countdown,
                      background: colors.primaryContainer,
                      foreground: colors.onPrimaryContainer,
                    ),
                    if (booking.isFullyPaid)
                      _InfoTag(
                        icon: Icons.check_circle_rounded,
                        label: 'Paid in full',
                        background: colors.secondaryContainer,
                        foreground: colors.onSecondaryContainer,
                      )
                    else
                      _InfoTag(
                        icon: Icons.payments_rounded,
                        label: '${formatMoney(booking.outstandingAmount)} due',
                        background: colors.tertiaryContainer,
                        foreground: colors.onTertiaryContainer,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({required this.date});

  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;

    return Container(
      width: 56,
      height: 62,
      decoration: BoxDecoration(
        color: colors.primary,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.28),
            blurRadius: 12,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            formatMonthLabel(date),
            style: textStyles.labelSmall?.copyWith(
              color: colors.onPrimary.withValues(alpha: 0.85),
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
              height: 1.1,
            ),
          ),
          Text(
            '${date.day}',
            style: textStyles.titleLarge?.copyWith(
              color: colors.onPrimary,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoTag extends StatelessWidget {
  const _InfoTag({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: context.textStyles.labelMedium?.copyWith(
                color: foreground,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
