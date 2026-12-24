import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/formatters/formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/notifyloop_app_bar.dart';
import '../../dashboard/data/booking_repository.dart';
import '../../dashboard/domain/booking.dart';
import 'widgets/event_category_tag.dart';

/// Form for editing an existing booking's details.
///
/// The amount already collected and the recorded payment history are preserved;
/// the total amount cannot be lowered below what has already been paid.
class EditBookingScreen extends StatefulWidget {
  const EditBookingScreen({
    super.key,
    required this.repository,
    required this.booking,
  });

  final BookingRepository repository;
  final Booking booking;

  static const clientNameFieldKey = Key('edit-booking-client-name');
  static const phoneFieldKey = Key('edit-booking-phone');
  static const eventNameFieldKey = Key('edit-booking-event-name');
  static const categoryFieldKey = Key('edit-booking-category');
  static const eventDateFieldKey = Key('edit-booking-event-date');
  static const totalAmountFieldKey = Key('edit-booking-total-amount');
  static const balanceDueDateFieldKey = Key('edit-booking-balance-due-date');
  static const notesFieldKey = Key('edit-booking-notes');
  static const saveButtonKey = Key('edit-booking-save');

  @override
  State<EditBookingScreen> createState() => _EditBookingScreenState();
}

class _EditBookingScreenState extends State<EditBookingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _clientNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _eventNameController = TextEditingController();
  final _eventDateController = TextEditingController();
  final _totalAmountController = TextEditingController();
  final _balanceDueDateController = TextEditingController();
  final _notesController = TextEditingController();

  late DateTime _eventDate;
  late DateTime _balanceDueDate;
  late EventCategory _category;
  bool _isSaving = false;
  bool _hasAttemptedSubmit = false;

  @override
  void initState() {
    super.initState();
    final booking = widget.booking;
    _clientNameController.text = booking.customerName;
    _phoneController.text = booking.phoneNumber;
    _eventNameController.text = booking.eventTitle;
    _eventDate = booking.eventDate;
    _eventDateController.text = formatEventDate(_eventDate);
    _totalAmountController.text = '${booking.totalAmount}';
    _balanceDueDate = booking.balanceDueDate;
    _balanceDueDateController.text = formatEventDate(_balanceDueDate);
    _category = booking.category;
    _notesController.text = booking.notes;
  }

  @override
  void dispose() {
    _clientNameController.dispose();
    _phoneController.dispose();
    _eventNameController.dispose();
    _eventDateController.dispose();
    _totalAmountController.dispose();
    _balanceDueDateController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  int? _parseAmount(String value) {
    final cleaned = value.replaceAll(',', '').trim();
    if (cleaned.isEmpty) return null;
    return int.tryParse(cleaned);
  }

  int get _outstandingAmount {
    final total = _parseAmount(_totalAmountController.text) ?? 0;
    return math.max(0, total - widget.booking.advanceAmount);
  }

  Future<void> _pickEventDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _eventDate,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10, 12, 31),
      helpText: 'Select event date',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _eventDate = picked;
      _eventDateController.text = formatEventDate(picked);
    });
    if (_hasAttemptedSubmit) {
      _formKey.currentState?.validate();
    }
  }

  Future<void> _pickBalanceDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _balanceDueDate,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10, 12, 31),
      helpText: 'Select balance due date',
    );
    if (picked == null || !mounted) return;
    setState(() {
      _balanceDueDate = picked;
      _balanceDueDateController.text = formatEventDate(picked);
    });
    if (_hasAttemptedSubmit) {
      _formKey.currentState?.validate();
    }
  }

  Future<void> _saveChanges() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() => _hasAttemptedSubmit = true);
      return;
    }

    final totalAmount = _parseAmount(_totalAmountController.text);
    if (totalAmount == null) return;

    setState(() => _isSaving = true);

    try {
      final existing = await widget.repository.fetchBookings();
      final current = existing
          .where((booking) => booking.id == widget.booking.id)
          .firstOrNull;
      if (current == null) {
        throw StateError('Booking no longer exists');
      }
      final updated = current.updateDetails(
        eventTitle: _eventNameController.text.trim(),
        customerName: _clientNameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        eventDate: _eventDate,
        totalAmount: totalAmount,
        balanceDueDate: _balanceDueDate,
        notes: _notesController.text.trim(),
        category: _category,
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
          content: Text("Couldn't save your changes. Please try again."),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final paidAmount = widget.booking.advanceAmount;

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
                      'Edit booking',
                      style: textStyles.headlineMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Update the details for ${widget.booking.id}. '
                      'Payments already recorded are kept.',
                      style: textStyles.bodyMedium?.copyWith(
                        color: colors.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 20),
                    AppCard(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          TextFormField(
                            key: EditBookingScreen.clientNameFieldKey,
                            controller: _clientNameController,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            decoration: _decoration(
                              context,
                              label: 'Client name',
                              hint: 'e.g. Ananya & Rohit Sharma',
                              icon: Icons.person_outline_rounded,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Enter the client name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: EditBookingScreen.phoneFieldKey,
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            textInputAction: TextInputAction.next,
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9+\-\s()]'),
                              ),
                            ],
                            decoration: _decoration(
                              context,
                              label: 'Phone number',
                              hint: 'e.g. 98765 43210',
                              icon: Icons.phone_outlined,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Enter the phone number';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: EditBookingScreen.eventNameFieldKey,
                            controller: _eventNameController,
                            textCapitalization: TextCapitalization.words,
                            textInputAction: TextInputAction.next,
                            decoration: _decoration(
                              context,
                              label: 'Event name',
                              hint: 'e.g. Sharma Wedding Reception',
                              icon: Icons.celebration_outlined,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Enter the event name';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          DropdownButtonFormField<EventCategory>(
                            key: EditBookingScreen.categoryFieldKey,
                            initialValue: _category,
                            isExpanded: true,
                            decoration: _decoration(
                              context,
                              label: 'Event category',
                              hint: 'Select a category',
                              icon: eventCategoryIcon(_category),
                            ),
                            items: [
                              for (final category in EventCategory.values)
                                DropdownMenuItem(
                                  value: category,
                                  child: Text(category.label),
                                ),
                            ],
                            onChanged: _isSaving
                                ? null
                                : (value) {
                                    if (value == null) return;
                                    setState(() => _category = value);
                                  },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: EditBookingScreen.eventDateFieldKey,
                            controller: _eventDateController,
                            readOnly: true,
                            onTap: _isSaving ? null : _pickEventDate,
                            decoration: _decoration(
                              context,
                              label: 'Event date',
                              hint: 'Select a date',
                              icon: Icons.calendar_month_rounded,
                              suffixIcon: const Icon(Icons.expand_more_rounded),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: EditBookingScreen.totalAmountFieldKey,
                            controller: _totalAmountController,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onChanged: (_) => setState(() {}),
                            decoration: _decoration(
                              context,
                              label: 'Total amount',
                              hint: 'In rupees',
                              prefixText: '₹ ',
                              icon: Icons.receipt_long_outlined,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Enter the total amount';
                              }
                              final amount = _parseAmount(value);
                              if (amount == null || amount <= 0) {
                                return 'Enter a total amount greater than zero';
                              }
                              if (amount < paidAmount) {
                                return 'Total amount cannot be less than the '
                                    'amount already paid';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          _EditPaymentSummary(
                            paidAmount: paidAmount,
                            outstanding: _outstandingAmount,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: EditBookingScreen.balanceDueDateFieldKey,
                            controller: _balanceDueDateController,
                            readOnly: true,
                            onTap: _isSaving ? null : _pickBalanceDueDate,
                            decoration: _decoration(
                              context,
                              label: 'Balance due date',
                              hint: 'Select a date',
                              icon: Icons.event_available_rounded,
                              suffixIcon: const Icon(Icons.expand_more_rounded),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: EditBookingScreen.notesFieldKey,
                            controller: _notesController,
                            keyboardType: TextInputType.multiline,
                            textCapitalization: TextCapitalization.sentences,
                            minLines: 2,
                            maxLines: 4,
                            decoration: _decoration(
                              context,
                              label: 'Notes (optional)',
                              hint: 'e.g. Setup time, preferences or reminders',
                              icon: Icons.sticky_note_2_outlined,
                              alignLabelWithHint: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    FilledButton.icon(
                      key: EditBookingScreen.saveButtonKey,
                      onPressed: _isSaving ? null : _saveChanges,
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
                      label: Text(_isSaving ? 'Saving...' : 'Save changes'),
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
    bool alignLabelWithHint = false,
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
      alignLabelWithHint: alignLabelWithHint,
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

class _EditPaymentSummary extends StatelessWidget {
  const _EditPaymentSummary({
    required this.paidAmount,
    required this.outstanding,
  });

  final int paidAmount;
  final int outstanding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final isSettled = outstanding == 0;
    final background = isSettled
        ? colors.secondaryContainer
        : colors.tertiaryContainer;
    final foreground = isSettled
        ? colors.onSecondaryContainer
        : colors.onTertiaryContainer;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Paid so far',
                  style: textStyles.labelMedium?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    formatMoney(paidAmount),
                    maxLines: 1,
                    style: textStyles.titleSmall?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Divider(height: 1, color: foreground.withValues(alpha: 0.2)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Outstanding balance',
                  style: textStyles.labelMedium?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    formatMoney(outstanding),
                    maxLines: 1,
                    style: textStyles.titleLarge?.copyWith(
                      color: foreground,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Payments and history are kept unchanged.',
            style: textStyles.bodySmall?.copyWith(
              color: foreground,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
