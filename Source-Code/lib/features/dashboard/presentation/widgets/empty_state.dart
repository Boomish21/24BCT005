import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_card.dart';

/// Friendly placeholder shown when a section has no data to display.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.compact = false,
    this.iconColor,
    this.iconBackground,
  });

  final IconData icon;
  final String title;
  final String message;

  /// Optional call to action rendered below the message.
  final Widget? action;

  /// Uses tighter spacing and smaller artwork for in-page sections.
  final bool compact;

  final Color? iconColor;
  final Color? iconBackground;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final badgeColor = iconBackground ?? colors.primaryContainer;
    final glyphColor = iconColor ?? colors.primary;

    return AppCard(
      radius: compact ? 20 : 28,
      padding: EdgeInsets.symmetric(
        horizontal: 24,
        vertical: compact ? 26 : 36,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: compact ? 64 : 88,
            height: compact ? 64 : 88,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.5),
              shape: BoxShape.circle,
            ),
            child: Container(
              width: compact ? 44 : 60,
              height: compact ? 44 : 60,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: badgeColor,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: compact ? 24 : 30, color: glyphColor),
            ),
          ),
          SizedBox(height: compact ? 16 : 20),
          Text(
            title,
            textAlign: TextAlign.center,
            style: (compact ? textStyles.titleMedium : textStyles.titleLarge)
                ?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                ),
          ),
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 340),
            child: Text(
              message,
              textAlign: TextAlign.center,
              style: textStyles.bodyMedium?.copyWith(
                color: colors.onSurfaceVariant,
                height: 1.45,
              ),
            ),
          ),
          if (action != null) ...[SizedBox(height: compact ? 18 : 24), action!],
        ],
      ),
    );
  }
}
