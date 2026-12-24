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
  }) : assert(totalAmount >= 0, 'totalAmount cannot be negative'),
       assert(advanceAmount >= 0, 'advanceAmount cannot be negative'),
       assert(
         advanceAmount <= totalAmount,
         'advanceAmount cannot exceed totalAmount',
       );

  final String id;
  final String eventTitle;
  final String customerName;
  final DateTime eventDate;

  /// Agreed price of the event, in whole rupees.
  final int totalAmount;

  /// Advance already collected from the customer, in whole rupees.
  final int advanceAmount;

  /// Amount still owed by the customer, in whole rupees.
  int get outstandingAmount => math.max(0, totalAmount - advanceAmount);

  bool get isFullyPaid => outstandingAmount == 0;

  /// Payment status derived from the advance collected so far.
  PaymentStatus get paymentStatus {
    if (isFullyPaid) return PaymentStatus.paid;
    if (advanceAmount <= 0) return PaymentStatus.unpaid;
    return PaymentStatus.partiallyPaid;
  }
}
