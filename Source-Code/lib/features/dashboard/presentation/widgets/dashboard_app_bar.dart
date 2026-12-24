import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

enum _AppBarAction { clearBookings }

/// App bar with the Notifyloop brand and an optional overflow menu.
class DashboardAppBar extends StatelessWidget implements PreferredSizeWidget {
  const DashboardAppBar({super.key, this.onClearBookings});

  /// When non-null, the overflow menu offers to clear all bookings.
  final VoidCallback? onClearBookings;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;

    return AppBar(
      titleSpacing: 20,
      title: Row(
        children: [
          const _BrandMark(),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              'Notifyloop',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: textStyles.titleLarge?.copyWith(
                color: colors.onSurface,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.6,
              ),
            ),
          ),
        ],
      ),
      actions: [
        if (onClearBookings != null)
          PopupMenuButton<_AppBarAction>(
            tooltip: 'More options',
            icon: const Icon(Icons.more_vert_rounded),
            position: PopupMenuPosition.under,
            onSelected: (action) {
              switch (action) {
                case _AppBarAction.clearBookings:
                  onClearBookings?.call();
              }
            },
            itemBuilder: (context) => [
              PopupMenuItem(
                value: _AppBarAction.clearBookings,
                child: Row(
                  children: [
                    Icon(
                      Icons.delete_outline_rounded,
                      size: 20,
                      color: context.colors.error,
                    ),
                    const SizedBox(width: 12),
                    const Flexible(child: Text('Clear all bookings')),
                  ],
                ),
              ),
            ],
          ),
        const SizedBox(width: 8),
      ],
    );
  }
}

class _BrandMark extends StatelessWidget {
  const _BrandMark();

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final gradientEnd = Color.lerp(colors.primary, Colors.white, 0.22)!;

    return Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [colors.primary, gradientEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: colors.primary.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Icon(
        Icons.notifications_rounded,
        color: colors.onPrimary,
        size: 22,
      ),
    );
  }
}
