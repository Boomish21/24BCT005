import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// Shared app bar with the Notifyloop brand and optional trailing actions.
class NotifyloopAppBar extends StatelessWidget implements PreferredSizeWidget {
  const NotifyloopAppBar({super.key, this.actions = const []});

  final List<Widget> actions;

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
      actions: [...actions, const SizedBox(width: 8)],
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
