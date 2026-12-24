import 'package:material_ui/material_ui.dart';

import '../../../../core/formatters/formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/info_tag.dart';
import '../../../dashboard/domain/booking.dart';

/// Card for one booking in the Bookings list.
///
/// Shows the event name, client name, event date, total amount and payment
/// status.
class BookingCard extends StatelessWidget {
  const BookingCard({super.key, required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _ClientAvatar(name: booking.customerName),
              const SizedBox(width: 12),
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
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textStyles.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              InfoTag(
                icon: Icons.event_rounded,
                label: formatEventDate(booking.eventDate),
                background: colors.surfaceContainerHigh,
                foreground: colors.onSurfaceVariant,
              ),
              _PaymentStatusTag(status: booking.paymentStatus),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            height: 1,
            color: colors.outlineVariant.withValues(alpha: 0.6),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Total amount',
                  style: textStyles.labelLarge?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    formatMoney(booking.totalAmount),
                    maxLines: 1,
                    style: textStyles.titleMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ClientAvatar extends StatelessWidget {
  const _ClientAvatar({required this.name});

  final String name;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        _initialsFor(name),
        style: context.textStyles.titleSmall?.copyWith(
          color: colors.onPrimaryContainer,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.2,
        ),
      ),
    );
  }
}

class _PaymentStatusTag extends StatelessWidget {
  const _PaymentStatusTag({required this.status});

  final PaymentStatus status;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (icon, label, background, foreground) = switch (status) {
      PaymentStatus.paid => (
        Icons.check_circle_rounded,
        'Paid in full',
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      PaymentStatus.partiallyPaid => (
        Icons.payments_rounded,
        'Advance paid',
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      PaymentStatus.unpaid => (
        Icons.error_outline_rounded,
        'Unpaid',
        colors.errorContainer,
        colors.onErrorContainer,
      ),
    };

    return InfoTag(
      icon: icon,
      label: label,
      background: background,
      foreground: foreground,
    );
  }
}

String _initialsFor(String name) {
  final parts = name
      .trim()
      .split(RegExp(r'[\s&]+'))
      .where((part) => part.isNotEmpty)
      .toList();
  if (parts.isEmpty) return '?';
  if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
  return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'
      .toUpperCase();
}
