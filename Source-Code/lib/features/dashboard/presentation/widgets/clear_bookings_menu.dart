import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

enum _ClearMenuAction { clearBookings }

/// Overflow menu containing the "Clear all bookings" action.
class ClearBookingsMenu extends StatelessWidget {
  const ClearBookingsMenu({super.key, required this.onClearBookings});

  final VoidCallback onClearBookings;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<_ClearMenuAction>(
      tooltip: 'More options',
      icon: const Icon(Icons.more_vert_rounded),
      position: PopupMenuPosition.under,
      onSelected: (action) {
        switch (action) {
          case _ClearMenuAction.clearBookings:
            onClearBookings();
        }
      },
      itemBuilder: (context) => [
        PopupMenuItem(
          value: _ClearMenuAction.clearBookings,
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
    );
  }
}
