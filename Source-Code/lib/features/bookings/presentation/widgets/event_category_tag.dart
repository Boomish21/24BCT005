import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/info_tag.dart';
import '../../../dashboard/domain/booking.dart';

/// Icon representing an [EventCategory] in forms, cards and details.
IconData eventCategoryIcon(EventCategory category) => switch (category) {
  EventCategory.wedding => Icons.favorite_rounded,
  EventCategory.birthday => Icons.cake_rounded,
  EventCategory.corporate => Icons.business_center_rounded,
  EventCategory.festival => Icons.celebration_rounded,
  EventCategory.other => Icons.category_rounded,
};

/// Compact pill showing a booking's event category.
class EventCategoryTag extends StatelessWidget {
  const EventCategoryTag({super.key, required this.category});

  final EventCategory category;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final (background, foreground) = switch (category) {
      EventCategory.wedding => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      EventCategory.birthday => (
        colors.tertiaryContainer,
        colors.onTertiaryContainer,
      ),
      EventCategory.corporate => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      EventCategory.festival => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      EventCategory.other => (
        colors.surfaceContainerHigh,
        colors.onSurfaceVariant,
      ),
    };

    return InfoTag(
      icon: eventCategoryIcon(category),
      label: category.label,
      background: background,
      foreground: foreground,
    );
  }
}
