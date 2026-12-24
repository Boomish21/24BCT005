// ignore_for_file: prefer_initializing_formals
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

/// Payment state of a booking, derived from how much of the total amount has
/// been collected as an advance.
enum PaymentStatus {
  /// No advance has been received yet.
  unpaid,

  /// Some advance has been received, but a balance is still outstanding.
  partiallyPaid,

  /// The full amount has been collected.
  paid,
}

/// A payment recorded against a booking.
@immutable
class BookingPayment {
  const BookingPayment({
    required this.amount,
    required this.date,
    this.notes = '',
  }) : assert(amount > 0, 'payment amount must be positive');

  /// Amount received, in whole rupees.
  final int amount;

  /// Calendar date the payment was received.
  final DateTime date;

  /// Optional note about how the payment was made or received.
  final String notes;

  Map<String, dynamic> toJson() => {
    'amount': amount,
    'date': date.toIso8601String(),
    'notes': notes,
  };

  factory BookingPayment.fromJson(Map<String, dynamic> json) {
    return BookingPayment(
      amount: (json['amount'] as num).toInt(),
      date: DateTime.parse(json['date'] as String),
      notes: json['notes'] as String? ?? '',
    );
  }
}

/// A single event booking handled by the service provider.
///
/// Money values are stored as whole rupees, which keeps additions exact.
@immutable
class Booking {
  const Booking({
    required this.id,
    required this.eventTitle,
    required this.customerName,
    required this.eventDate,
    required this.totalAmount,
    required this.advanceAmount,
    this.phoneNumber = '',
    DateTime? balanceDueDate,
    this.payments = const [],
  }) : _balanceDueDate = balanceDueDate,
       assert(totalAmount >= 0, 'totalAmount cannot be negative'),
       assert(advanceAmount >= 0, 'advanceAmount cannot be negative'),
       assert(
         advanceAmount <= totalAmount,
         'advanceAmount cannot exceed totalAmount',
       );

  final String id;
  final String eventTitle;
  final String customerName;
  final String phoneNumber;
  final DateTime eventDate;
  final DateTime? _balanceDueDate;

  /// Calendar date by which the outstanding balance should be collected.
  ///
  /// Falls back to [eventDate] for bookings created before due dates were
  /// recorded.
  DateTime get balanceDueDate => _balanceDueDate ?? eventDate;

  /// Agreed price of the event, in whole rupees.
  final int totalAmount;

  /// Advance already collected from the customer, in whole rupees.
  final int advanceAmount;

  /// Payments recorded against this booking, in the order they were added.
  final List<BookingPayment> payments;

  /// Amount still owed by the customer, in whole rupees.
  int get outstandingAmount => math.max(0, totalAmount - advanceAmount);

  bool get isFullyPaid => outstandingAmount == 0;

  /// Payment status derived from the advance collected so far.
  PaymentStatus get paymentStatus {
    if (isFullyPaid) return PaymentStatus.paid;
    if (advanceAmount <= 0) return PaymentStatus.unpaid;
    return PaymentStatus.partiallyPaid;
  }

  /// Returns a copy with [payment] applied to the collected amount.
  ///
  /// Throws if the payment is not positive or exceeds the outstanding balance.
  Booking recordPayment(BookingPayment payment) {
    if (payment.amount <= 0) {
      throw ArgumentError.value(
        payment.amount,
        'payment.amount',
        'Payment amount must be greater than zero',
      );
    }
    if (payment.amount > outstandingAmount) {
      throw StateError('Payment exceeds the outstanding balance');
    }
    return Booking(
      id: id,
      eventTitle: eventTitle,
      customerName: customerName,
      phoneNumber: phoneNumber,
      eventDate: eventDate,
      totalAmount: totalAmount,
      advanceAmount: advanceAmount + payment.amount,
      balanceDueDate: _balanceDueDate,
      payments: List.unmodifiable([...payments, payment]),
    );
  }

  /// Returns a copy with editable booking details replaced.
  ///
  /// The collected amount, payment history and booking id are preserved.
  /// Throws if [totalAmount] is less than the amount already paid.
  Booking updateDetails({
    required String eventTitle,
    required String customerName,
    required String phoneNumber,
    required DateTime eventDate,
    required int totalAmount,
    required DateTime balanceDueDate,
  }) {
    if (totalAmount < advanceAmount) {
      throw ArgumentError.value(
        totalAmount,
        'totalAmount',
        'Total amount cannot be less than the amount already paid',
      );
    }
    return Booking(
      id: id,
      eventTitle: eventTitle,
      customerName: customerName,
      phoneNumber: phoneNumber,
      eventDate: eventDate,
      totalAmount: totalAmount,
      advanceAmount: advanceAmount,
      balanceDueDate: balanceDueDate,
      payments: payments,
    );
  }

  /// Serializes the booking for local persistence.
  Map<String, dynamic> toJson() => {
    'id': id,
    'eventTitle': eventTitle,
    'customerName': customerName,
    'phoneNumber': phoneNumber,
    'eventDate': eventDate.toIso8601String(),
    'totalAmount': totalAmount,
    'advanceAmount': advanceAmount,
    if (_balanceDueDate != null)
      'balanceDueDate': _balanceDueDate.toIso8601String(),
    'payments': payments.map((payment) => payment.toJson()).toList(),
  };

  /// Restores a booking previously encoded with [toJson].
  factory Booking.fromJson(Map<String, dynamic> json) {
    return Booking(
      id: json['id'] as String,
      eventTitle: json['eventTitle'] as String,
      customerName: json['customerName'] as String,
      phoneNumber: json['phoneNumber'] as String? ?? '',
      eventDate: DateTime.parse(json['eventDate'] as String),
      totalAmount: (json['totalAmount'] as num).toInt(),
      advanceAmount: (json['advanceAmount'] as num).toInt(),
      balanceDueDate: json['balanceDueDate'] == null
          ? null
          : DateTime.parse(json['balanceDueDate'] as String),
      payments: (json['payments'] as List<dynamic>? ?? const <dynamic>[])
          .map((item) => BookingPayment.fromJson(item as Map<String, dynamic>))
          .toList(growable: false),
    );
  }
}
