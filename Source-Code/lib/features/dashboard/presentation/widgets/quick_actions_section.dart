import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';

/// Quick-action shortcuts shown on the dashboard for common tasks.
class QuickActionsSection extends StatelessWidget {
  const QuickActionsSection({
    super.key,
    required this.onNewBooking,
    required this.onOpenCalendar,
    required this.onOpenBalanceDue,
    this.newBookingKey,
    this.calendarKey,
    this.balanceDueKey,
  });

  final VoidCallback onNewBooking;
  final VoidCallback onOpenCalendar;
  final VoidCallback onOpenBalanceDue;

  final Key? newBookingKey;
  final Key? calendarKey;
  final Key? balanceDueKey;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;

    final items = [
      _QuickActionData(
        key: newBookingKey,
        icon: Icons.add_circle_outline_rounded,
        label: 'New Booking',
        iconBackground: colors.primaryContainer,
        iconColor: colors.onPrimaryContainer,
        onTap: onNewBooking,
      ),
      _QuickActionData(
        key: calendarKey,
        icon: Icons.calendar_month_rounded,
        label: 'Event Calendar',
        iconBackground: colors.secondaryContainer,
        iconColor: colors.onSecondaryContainer,
        onTap: onOpenCalendar,
      ),
      _QuickActionData(
        key: balanceDueKey,
        icon: Icons.notifications_active_rounded,
        label: 'Balance Due Tracker',
        iconBackground: colors.tertiaryContainer,
        iconColor: colors.onTertiaryContainer,
        onTap: onOpenBalanceDue,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Quick actions',
          style: textStyles.titleLarge?.copyWith(
            color: colors.onSurface,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= 420) {
              return IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < items.length; i++) ...[
                      if (i > 0) const SizedBox(width: 10),
                      Expanded(child: _QuickActionTile(data: items[i])),
                    ],
                  ],
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var i = 0; i < items.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _QuickActionRow(data: items[i]),
                ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _QuickActionData {
  const _QuickActionData({
    required this.key,
    required this.icon,
    required this.label,
    required this.iconBackground,
    required this.iconColor,
    required this.onTap,
  });

  final Key? key;
  final IconData icon;
  final String label;
  final Color iconBackground;
  final Color iconColor;
  final VoidCallback onTap;
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({required this.data});

  final _QuickActionData data;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: data.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: data.key,
          onTap: data.onTap,
          borderRadius: BorderRadius.circular(20),
          child: AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: data.iconBackground,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(data.icon, size: 21, color: data.iconColor),
                ),
                const SizedBox(height: 10),
                Text(
                  data.label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                  style: context.textStyles.labelLarge?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w700,
                    height: 1.2,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuickActionRow extends StatelessWidget {
  const _QuickActionRow({required this.data});

  final _QuickActionData data;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Semantics(
      button: true,
      label: data.label,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: data.key,
          onTap: data.onTap,
          borderRadius: BorderRadius.circular(20),
          child: AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: data.iconBackground,
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(data.icon, size: 21, color: data.iconColor),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    data.label,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: context.textStyles.titleSmall?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
