import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/formatters/formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/notifyloop_app_bar.dart';
import '../../dashboard/data/booking_repository.dart';
import '../../dashboard/domain/booking.dart';

/// Form for recording a payment against an existing booking.
class RecordPaymentScreen extends StatefulWidget {
  const RecordPaymentScreen({
    super.key,
    required this.repository,
    required this.booking,
  });

  final BookingRepository repository;
  final Booking booking;

  static const amountFieldKey = Key('record-payment-amount');
  static const dateFieldKey = Key('record-payment-date');
  static const notesFieldKey = Key('record-payment-notes');
  static const saveButtonKey = Key('record-payment-save');

  @override
  State<RecordPaymentScreen> createState() => _RecordPaymentScreenState();
}

class _RecordPaymentScreenState extends State<RecordPaymentScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _notesController = TextEditingController();
  late final TextEditingController _dateController;
  late DateTime _paymentDate;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _paymentDate = DateTime(now.year, now.month, now.day);
    _dateController = TextEditingController(
      text: formatEventDate(_paymentDate),
    );
  }

  @override
  void dispose() {
    _amountController.dispose();
    _notesController.dispose();
    _dateController.dispose();
    super.dispose();
  }

  int? _parseAmount(String value) {
    final cleaned = value.replaceAll(',', '').trim();
    if (cleaned.isEmpty) return null;
    return int.tryParse(cleaned);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _paymentDate,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10, 12, 31),
      helpText: 'Select payment date',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _paymentDate = picked;
      _dateController.text = formatEventDate(picked);
    });
  }

  Future<void> _savePayment() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final amount = _parseAmount(_amountController.text);
    if (amount == null) return;

    setState(() => _isSaving = true);

    try {
      final existing = await widget.repository.fetchBookings();
      final current = existing
          .where((booking) => booking.id == widget.booking.id)
          .firstOrNull;
      if (current == null) {
        throw StateError('Booking no longer exists');
      }
      if (amount > current.outstandingAmount) {
        if (!mounted) return;
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Payment cannot exceed the outstanding balance'),
          ),
        );
        return;
      }

      final updated = current.recordPayment(
        BookingPayment(
          amount: amount,
          date: _paymentDate,
          notes: _notesController.text.trim(),
        ),
      );
      await widget.repository.replaceAll([
        for (final booking in existing)
          if (booking.id == updated.id) updated else booking,
      ]);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't record the payment. Please try again."),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final outstanding = widget.booking.outstandingAmount;

    return Scaffold(
      appBar: const NotifyloopAppBar(),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Record payment',
                      style: textStyles.headlineMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${widget.booking.eventTitle} · '
                      '${widget.booking.customerName}',
                      style: textStyles.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: colors.tertiaryContainer,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.account_balance_wallet_outlined,
                            color: colors.onTertiaryContainer,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Outstanding balance',
                                  style: textStyles.labelMedium?.copyWith(
                                    color: colors.onTertiaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  formatMoney(outstanding),
                                  style: textStyles.titleLarge?.copyWith(
                                    color: colors.onTertiaryContainer,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    AppCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            key: RecordPaymentScreen.amountFieldKey,
                            controller: _amountController,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            decoration: _decoration(
                              context,
                              label: 'Payment amount',
                              hint: 'In rupees',
                              icon: Icons.payments_outlined,
                              prefixText: '₹ ',
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Enter the payment amount';
                              }
                              final amount = _parseAmount(value);
                              if (amount == null || amount <= 0) {
                                return 'Enter an amount greater than zero';
                              }
                              if (amount > outstanding) {
                                return 'Payment cannot exceed the outstanding '
                                    'balance';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: RecordPaymentScreen.dateFieldKey,
                            controller: _dateController,
                            readOnly: true,
                            onTap: _isSaving ? null : _pickDate,
                            decoration: _decoration(
                              context,
                              label: 'Payment date',
                              hint: 'Select a date',
                              icon: Icons.calendar_month_rounded,
                              suffixIcon: const Icon(Icons.expand_more_rounded),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: RecordPaymentScreen.notesFieldKey,
                            controller: _notesController,
                            minLines: 2,
                            maxLines: 4,
                            textCapitalization: TextCapitalization.sentences,
                            decoration: _decoration(
                              context,
                              label: 'Notes (optional)',
                              hint: 'e.g. UPI transfer, cash received',
                              icon: Icons.notes_rounded,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      key: RecordPaymentScreen.saveButtonKey,
                      onPressed: _isSaving ? null : _savePayment,
                      icon: _isSaving
                          ? SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: colors.onPrimary,
                              ),
                            )
                          : const Icon(Icons.check_rounded),
                      label: Text(_isSaving ? 'Saving...' : 'Save payment'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _decoration(
    BuildContext context, {
    required String label,
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
    String? prefixText,
  }) {
    final colors = context.colors;
    final palette = context.palette;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: palette.cardBorder),
    );

    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon, size: 20),
      prefixText: prefixText,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: palette.pageBackground,
      border: border,
      enabledBorder: border,
      disabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.primary, width: 1.6),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: colors.error, width: 1.6),
      ),
    );
  }
}
