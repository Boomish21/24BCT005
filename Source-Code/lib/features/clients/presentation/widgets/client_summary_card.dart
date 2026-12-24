import 'package:material_ui/material_ui.dart';

import '../../../../core/formatters/formatters.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';
import '../../../../core/widgets/info_tag.dart';
import '../../domain/client_directory.dart';

/// Card showing a client's contact details, booking count and balance.
class ClientSummaryCard extends StatelessWidget {
  const ClientSummaryCard({super.key, required this.client, this.onTap});

  final ClientSummary client;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final hasOutstanding = client.outstandingBalance > 0;
    final bookingCount = client.totalBookings;

    final card = AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: colors.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  Icons.person_rounded,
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
                      client.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: textStyles.titleMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Padding(
                          padding: const EdgeInsets.only(top: 1),
                          child: Icon(
                            Icons.phone_outlined,
                            size: 16,
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            client.hasPhoneNumber
                                ? client.phoneNumber
                                : 'No phone number',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: textStyles.bodyMedium?.copyWith(
                              color: colors.onSurfaceVariant,
                              height: 1.3,
                              fontStyle: client.hasPhoneNumber
                                  ? FontStyle.normal
                                  : FontStyle.italic,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              if (onTap != null) ...[
                const SizedBox(width: 8),
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Icon(
                    Icons.chevron_right_rounded,
                    size: 22,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              InfoTag(
                icon: Icons.event_note_rounded,
                label:
                    '$bookingCount ${bookingCount == 1 ? 'booking' : 'bookings'}',
                background: colors.primaryContainer,
                foreground: colors.onPrimaryContainer,
              ),
              InfoTag(
                icon: hasOutstanding
                    ? Icons.account_balance_wallet_outlined
                    : Icons.check_circle_outline_rounded,
                label: hasOutstanding ? 'Balance due' : 'Paid in full',
                background: hasOutstanding
                    ? colors.tertiaryContainer
                    : colors.secondaryContainer,
                foreground: hasOutstanding
                    ? colors.onTertiaryContainer
                    : colors.onSecondaryContainer,
              ),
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
                  'Outstanding balance',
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
                    formatMoney(client.outstandingBalance),
                    maxLines: 1,
                    style: textStyles.titleMedium?.copyWith(
                      color: hasOutstanding
                          ? colors.tertiary
                          : colors.onSurface,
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

    if (onTap == null) return card;
    return Semantics(
      button: true,
      label: 'Open bookings for ${client.name}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: card,
      ),
    );
  }
}
