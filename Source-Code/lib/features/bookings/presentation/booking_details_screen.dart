import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/formatters/formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/centered_message.dart';
import '../../../core/widgets/notifyloop_app_bar.dart';
import '../../dashboard/data/booking_repository.dart';
import '../../dashboard/domain/booking.dart';
import '../../dashboard/presentation/widgets/empty_state.dart';
import '../data/phone_dialer_service.dart';
import '../domain/payment_receipt.dart';
import 'booking_form_screen.dart';
import 'edit_booking_screen.dart';
import 'record_payment_screen.dart';
import 'widgets/event_category_tag.dart';
import 'widgets/payment_status_tag.dart';

/// Details for one booking, including amounts and recorded payment history.
class BookingDetailsScreen extends StatefulWidget {
  const BookingDetailsScreen({
    super.key,
    required this.repository,
    required this.bookingId,
    this.dialerLauncher = defaultPhoneDialerLauncher,
  });

  final BookingRepository repository;
  final String bookingId;
  final PhoneDialerLauncher dialerLauncher;

  static const editButtonKey = Key('edit-booking-button');
  static const duplicateButtonKey = Key('duplicate-booking-button');
  static const deleteButtonKey = Key('delete-booking-button');
  static const callClientButtonKey = Key('call-client-button');
  static const categoryKey = Key('booking-details-category');
  static const notesKey = Key('booking-details-notes');

  /// Key for the Copy Receipt button of the payment at [index] (newest first).
  static Key copyReceiptButtonKey(int index) =>
      Key('copy-receipt-button-$index');

  @override
  State<BookingDetailsScreen> createState() => _BookingDetailsScreenState();
}

class _BookingDetailsScreenState extends State<BookingDetailsScreen> {
  Booking? _booking;
  Object? _error;
  bool _isLoading = true;
  bool _isDeleting = false;

  @override
  void initState() {
    super.initState();
    _loadBooking();
  }

  Future<void> _loadBooking() async {
    try {
      final bookings = await widget.repository.fetchBookings();
      if (!mounted) return;
      final booking = bookings
          .where((item) => item.id == widget.bookingId)
          .firstOrNull;
      setState(() {
        _booking = booking;
        _error = booking == null ? StateError('Booking not found') : null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  Future<void> _reload() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    await _loadBooking();
  }

  Future<void> _recordPayment(Booking booking) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => RecordPaymentScreen(
          repository: widget.repository,
          booking: booking,
        ),
      ),
    );
    if (!mounted || saved != true) return;
    await _reload();
  }

  Future<void> _editBooking(Booking booking) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            EditBookingScreen(repository: widget.repository, booking: booking),
      ),
    );
    if (!mounted || saved != true) return;
    await _reload();
  }

  Future<void> _duplicateBooking(Booking booking) async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BookingFormScreen(
          repository: widget.repository,
          initialBooking: booking,
        ),
      ),
    );
    if (!mounted || saved != true) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Booking duplicated.')),
    );
  }

  Future<void> _callClient(Booking booking) async {
    final phone = booking.phoneNumber.trim();
    if (phone.isEmpty) return;
    final launched = await widget.dialerLauncher(buildDialUri(phone));
    if (!mounted || launched) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Couldn't open the phone dialer.")),
    );
  }

  Future<void> _deleteBooking(Booking booking) async {
    final colors = context.colors;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_outline_rounded),
        title: const Text('Delete booking?'),
        content: Text(
          'This permanently removes "${booking.eventTitle}" for '
          '${booking.customerName}, including its payment history. '
          'This action cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: colors.error,
              foregroundColor: colors.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    setState(() => _isDeleting = true);
    try {
      final existing = await widget.repository.fetchBookings();
      await widget.repository.replaceAll([
        for (final item in existing)
          if (item.id != widget.bookingId) item,
      ]);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isDeleting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't delete this booking. Please try again."),
        ),
      );
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final booking = _booking;
    final canRecordPayment =
        !_isLoading &&
        !_isDeleting &&
        _error == null &&
        booking != null &&
        booking.outstandingAmount > 0;

    return Scaffold(
      appBar: const NotifyloopAppBar(),
      body: SafeArea(top: false, child: _buildBody(booking)),
      floatingActionButton: canRecordPayment
          ? FloatingActionButton.extended(
              heroTag: 'record-payment-${booking.id}',
              onPressed: () => _recordPayment(booking),
              icon: const Icon(Icons.payments_rounded),
              label: const Text('Record payment'),
            )
          : null,
    );
  }

  Widget _buildBody(Booking? booking) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null || booking == null) {
      final colors = context.colors;
      return CenteredMessage(
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          iconColor: colors.onErrorContainer,
          iconBackground: colors.errorContainer,
          title: "Couldn't load this booking",
          message:
              'Something went wrong while fetching this booking. '
              'Please try again.',
          action: FilledButton.icon(
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ),
      );
    }

    return _BookingDetailsContent(
      booking: booking,
      onEdit: _isDeleting ? null : () => _editBooking(booking),
      onDuplicate: _isDeleting ? null : () => _duplicateBooking(booking),
      onCallClient: _isDeleting ? null : () => _callClient(booking),
      onDelete: _isDeleting ? null : () => _deleteBooking(booking),
    );
  }
}

class _BookingDetailsContent extends StatelessWidget {
  const _BookingDetailsContent({
    required this.booking,
    required this.onEdit,
    required this.onDuplicate,
    required this.onCallClient,
    required this.onDelete,
  });

  final Booking booking;
  final VoidCallback? onEdit;
  final VoidCallback? onDuplicate;
  final VoidCallback? onCallClient;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final payments = booking.payments.toList()
      ..sort((a, b) => b.date.compareTo(a.date));

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 12,
                runSpacing: 8,
                children: [
                  Text(
                    'Booking details',
                    style: textStyles.headlineMedium?.copyWith(
                      color: colors.onSurface,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.8,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        key: BookingDetailsScreen.editButtonKey,
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('Edit booking'),
                      ),
                      OutlinedButton.icon(
                        key: BookingDetailsScreen.duplicateButtonKey,
                        onPressed: onDuplicate,
                        icon: const Icon(Icons.copy_rounded, size: 18),
                        label: const Text('Duplicate'),
                      ),
                      OutlinedButton.icon(
                        key: BookingDetailsScreen.deleteButtonKey,
                        onPressed: onDelete,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: colors.error,
                          side: BorderSide(
                            color: colors.error.withValues(alpha: 0.5),
                          ),
                        ),
                        icon: const Icon(
                          Icons.delete_outline_rounded,
                          size: 18,
                        ),
                        label: const Text('Delete booking'),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                booking.id,
                style: textStyles.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 20),
              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            booking.eventTitle,
                            style: textStyles.titleLarge?.copyWith(
                              color: colors.onSurface,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.3,
                              height: 1.25,
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        PaymentStatusTag(status: booking.paymentStatus),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        EventCategoryTag(
                          key: BookingDetailsScreen.categoryKey,
                          category: booking.category,
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _DetailRow(
                      icon: Icons.person_outline_rounded,
                      label: booking.customerName,
                    ),
                    if (booking.phoneNumber.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      _DetailRow(
                        icon: Icons.phone_outlined,
                        label: booking.phoneNumber,
                      ),
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: OutlinedButton.icon(
                          key: BookingDetailsScreen.callClientButtonKey,
                          onPressed: onCallClient,
                          icon: const Icon(Icons.call_outlined, size: 18),
                          label: const Text('Call Client'),
                        ),
                      ),
                    ],
                    const SizedBox(height: 8),
                    _DetailRow(
                      icon: Icons.event_rounded,
                      label: formatEventDate(booking.eventDate),
                    ),
                    const SizedBox(height: 8),
                    _DetailRow(
                      icon: Icons.event_available_rounded,
                      label:
                          'Balance due ${formatEventDate(booking.balanceDueDate)}',
                    ),
                    if (booking.notes.trim().isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Divider(height: 1, color: colors.outlineVariant),
                      const SizedBox(height: 14),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.sticky_note_2_outlined,
                            size: 18,
                            color: colors.onSurfaceVariant,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Notes',
                                  style: textStyles.labelMedium?.copyWith(
                                    color: colors.onSurfaceVariant,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  booking.notes.trim(),
                                  key: BookingDetailsScreen.notesKey,
                                  style: textStyles.bodyMedium?.copyWith(
                                    color: colors.onSurface,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              AppCard(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Payment summary',
                      style: textStyles.titleMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 14),
                    _AmountRow(
                      label: 'Total amount',
                      value: formatMoney(booking.totalAmount),
                    ),
                    const SizedBox(height: 10),
                    _AmountRow(
                      label: 'Paid so far',
                      value: formatMoney(booking.advanceAmount),
                      valueColor: colors.secondary,
                    ),
                    const SizedBox(height: 12),
                    Divider(height: 1, color: colors.outlineVariant),
                    const SizedBox(height: 12),
                    _AmountRow(
                      label: 'Outstanding balance',
                      value: formatMoney(booking.outstandingAmount),
                      valueColor: booking.isFullyPaid
                          ? colors.secondary
                          : colors.tertiary,
                      emphasize: true,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Payment history',
                      style: textStyles.titleLarge?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: colors.primaryContainer,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${payments.length}',
                      style: textStyles.labelMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              if (payments.isEmpty)
                const EmptyState(
                  compact: true,
                  icon: Icons.history_rounded,
                  title: 'No payments recorded yet',
                  message:
                      'Payments you record for this booking will appear here '
                      'with the amount, date and notes.',
                )
              else
                for (var i = 0; i < payments.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _PaymentHistoryCard(
                      booking: booking,
                      payment: payments[i],
                      copyReceiptKey: BookingDetailsScreen.copyReceiptButtonKey(
                        i,
                      ),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Row(
      children: [
        Icon(icon, size: 18, color: colors.onSurfaceVariant),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            label,
            style: context.textStyles.bodyMedium?.copyWith(
              color: colors.onSurfaceVariant,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final Color? valueColor;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;

    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: (emphasize ? textStyles.titleSmall : textStyles.bodyMedium)
                ?.copyWith(
                  color: emphasize ? colors.onSurface : colors.onSurfaceVariant,
                  fontWeight: emphasize ? FontWeight.w700 : FontWeight.w600,
                ),
          ),
        ),
        const SizedBox(width: 12),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              value,
              maxLines: 1,
              style:
                  (emphasize ? textStyles.titleMedium : textStyles.titleSmall)
                      ?.copyWith(
                        color: valueColor ?? colors.onSurface,
                        fontWeight: FontWeight.w800,
                      ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PaymentHistoryCard extends StatelessWidget {
  const _PaymentHistoryCard({
    required this.booking,
    required this.payment,
    required this.copyReceiptKey,
  });

  final Booking booking;
  final BookingPayment payment;
  final Key copyReceiptKey;

  Future<void> _copyReceipt(BuildContext context) async {
    final receipt = buildPaymentReceiptText(booking: booking, payment: payment);
    await Clipboard.setData(ClipboardData(text: receipt));
    if (!context.mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Receipt copied.')));
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final notes = payment.notes.trim();

    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: colors.secondaryContainer,
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(
              Icons.payments_rounded,
              size: 21,
              color: colors.onSecondaryContainer,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  formatMoney(payment.amount),
                  style: textStyles.titleMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  formatEventDate(payment.date),
                  style: textStyles.bodySmall?.copyWith(
                    color: colors.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (notes.isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    notes,
                    style: textStyles.bodyMedium?.copyWith(
                      color: colors.onSurfaceVariant,
                      height: 1.35,
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    key: copyReceiptKey,
                    onPressed: () => _copyReceipt(context),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    icon: const Icon(Icons.copy_rounded, size: 16),
                    label: const Text('Copy Receipt'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
