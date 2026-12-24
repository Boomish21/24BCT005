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

/// Form for adding a new booking to the shared repository.
class BookingFormScreen extends StatefulWidget {
  const BookingFormScreen({
    super.key,
    required this.repository,
    this.initialBooking,
  });

  final BookingRepository repository;

  /// Optional booking used to prefill a new booking when duplicating.
  ///
  /// Copies client, event name, phone number, category, total amount and notes,
  /// while leaving dates blank, advance paid at zero, and generating a new ID
  /// with no payment history.
  final Booking? initialBooking;

  static const clientNameFieldKey = Key('new-booking-client-name');
  static const phoneFieldKey = Key('new-booking-phone');
  static const eventNameFieldKey = Key('new-booking-event-name');
  static const categoryFieldKey = Key('new-booking-category');
  static const eventDateFieldKey = Key('new-booking-event-date');
  static const totalAmountFieldKey = Key('new-booking-total-amount');
  static const advancePaidFieldKey = Key('new-booking-advance-paid');
  static const balanceDueDateFieldKey = Key('new-booking-balance-due-date');
  static const notesFieldKey = Key('new-booking-notes');
  static const saveButtonKey = Key('new-booking-save');

  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _clientNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _eventNameController = TextEditingController();
  final _eventDateController = TextEditingController();
  final _totalAmountController = TextEditingController();
  final _advancePaidController = TextEditingController();
  final _balanceDueDateController = TextEditingController();
  final _notesController = TextEditingController();

  DateTime? _eventDate;
  DateTime? _balanceDueDate;
  EventCategory _category = EventCategory.other;
  bool _isSaving = false;
  bool _hasAttemptedSubmit = false;

  @override
  void initState() {
    super.initState();
    final initial = widget.initialBooking;
    if (initial == null) return;
    _clientNameController.text = initial.customerName;
    _phoneController.text = initial.phoneNumber;
    _eventNameController.text = initial.eventTitle;
    _totalAmountController.text = '${initial.totalAmount}';
    _advancePaidController.text = '0';
    _category = initial.category;
    _notesController.text = initial.notes;
  }

  @override
  void dispose() {
    _clientNameController.dispose();
    _phoneController.dispose();
    _eventNameController.dispose();
    _eventDateController.dispose();
    _totalAmountController.dispose();
    _advancePaidController.dispose();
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
    final advance = _parseAmount(_advancePaidController.text) ?? 0;
    return math.max(0, total - advance);
  }

  Future<void> _pickEventDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _eventDate ?? now,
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
      initialDate: _balanceDueDate ?? _eventDate ?? now,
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

  String _nextBookingId(Iterable<Booking> bookings) {
    var maxNumber = 1000;
    final pattern = RegExp(r'^BK-(\d+)$');
    for (final booking in bookings) {
      final match = pattern.firstMatch(booking.id);
      if (match == null) continue;
      final number = int.tryParse(match.group(1)!);
      if (number != null && number > maxNumber) {
        maxNumber = number;
      }
    }
    return 'BK-${maxNumber + 1}';
  }

  Future<void> _saveBooking() async {
    FocusScope.of(context).unfocus();
    if (!(_formKey.currentState?.validate() ?? false)) {
      setState(() => _hasAttemptedSubmit = true);
      return;
    }

    final eventDate = _eventDate;
    final balanceDueDate = _balanceDueDate;
    final totalAmount = _parseAmount(_totalAmountController.text);
    final advanceAmount = _parseAmount(_advancePaidController.text);
    if (eventDate == null ||
        balanceDueDate == null ||
        totalAmount == null ||
        advanceAmount == null) {
      return;
    }

    setState(() => _isSaving = true);

    try {
      final existing = await widget.repository.fetchBookings();
      final booking = Booking(
        id: _nextBookingId(existing),
        eventTitle: _eventNameController.text.trim(),
        customerName: _clientNameController.text.trim(),
        phoneNumber: _phoneController.text.trim(),
        eventDate: eventDate,
        totalAmount: totalAmount,
        advanceAmount: advanceAmount,
        balanceDueDate: balanceDueDate,
        notes: _notesController.text.trim(),
        category: _category,
      );
      await widget.repository.replaceAll([...existing, booking]);
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't save your booking. Please try again."),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;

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
                      'New booking',
                      style: textStyles.headlineMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Add the client and event details, then record the '
                      'payment received so far.',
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
                            key: BookingFormScreen.clientNameFieldKey,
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
                            key: BookingFormScreen.phoneFieldKey,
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
                            key: BookingFormScreen.eventNameFieldKey,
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
                            key: BookingFormScreen.categoryFieldKey,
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
                            key: BookingFormScreen.eventDateFieldKey,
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
                            validator: (_) => _eventDate == null
                                ? 'Select the event date'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: BookingFormScreen.totalAmountFieldKey,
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
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: BookingFormScreen.advancePaidFieldKey,
                            controller: _advancePaidController,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            onChanged: (_) => setState(() {}),
                            decoration: _decoration(
                              context,
                              label: 'Advance paid',
                              hint: 'In rupees',
                              prefixText: '₹ ',
                              icon: Icons.payments_outlined,
                            ),
                            validator: (value) {
                              if (value == null || value.trim().isEmpty) {
                                return 'Enter the advance paid';
                              }
                              final advance = _parseAmount(value);
                              if (advance == null || advance < 0) {
                                return 'Enter a valid advance amount';
                              }
                              final total = _parseAmount(
                                _totalAmountController.text,
                              );
                              if (total != null &&
                                  total > 0 &&
                                  advance > total) {
                                return 'Advance paid cannot exceed the '
                                    'total amount';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 16),
                          _OutstandingBalanceCard(
                            outstanding: _outstandingAmount,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: BookingFormScreen.balanceDueDateFieldKey,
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
                            validator: (_) => _balanceDueDate == null
                                ? 'Select the balance due date'
                                : null,
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            key: BookingFormScreen.notesFieldKey,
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
                      key: BookingFormScreen.saveButtonKey,
                      onPressed: _isSaving ? null : _saveBooking,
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
                      label: Text(_isSaving ? 'Saving...' : 'Save booking'),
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

class _OutstandingBalanceCard extends StatelessWidget {
  const _OutstandingBalanceCard({required this.outstanding});

  final int outstanding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final isSettled = outstanding == 0;
    final foreground = isSettled
        ? colors.onSecondaryContainer
        : colors.onTertiaryContainer;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isSettled ? colors.secondaryContainer : colors.tertiaryContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(
            isSettled
                ? Icons.check_circle_outline_rounded
                : Icons.account_balance_wallet_outlined,
            color: isSettled
                ? colors.onSecondaryContainer
                : colors.onTertiaryContainer,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Outstanding balance',
                  style: textStyles.labelMedium?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  formatMoney(outstanding),
                  style: textStyles.titleLarge?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isSettled ? 'Paid in full' : 'Still to collect',
                  style: textStyles.bodySmall?.copyWith(
                    color: foreground,
                    fontWeight: FontWeight.w600,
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
