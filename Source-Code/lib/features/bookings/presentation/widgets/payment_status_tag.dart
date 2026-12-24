import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/info_tag.dart';
import '../../../dashboard/domain/booking.dart';

/// Pill showing a booking's derived payment status.
class PaymentStatusTag extends StatelessWidget {
  const PaymentStatusTag({super.key, required this.status});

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
