import 'package:flutter/foundation.dart';

import '../../bookings/domain/booking_list_order.dart';
import '../../dashboard/domain/booking.dart';

/// A client derived from one or more bookings.
@immutable
class ClientSummary {
  const ClientSummary({
    required this.groupKey,
    required this.name,
    required this.phoneNumber,
    required this.bookings,
  });

  /// Stable key used to group and navigate to this client.
  final String groupKey;

  /// Display name taken from the client's bookings.
  final String name;

  /// Display phone number, or an empty string when none was recorded.
  final String phoneNumber;

  /// Bookings belonging to this client in the Bookings list order.
  final List<Booking> bookings;

  bool get hasPhoneNumber => phoneNumber.isNotEmpty;

  int get totalBookings => bookings.length;

  int get outstandingBalance => bookings.fold<int>(
    0,
    (total, booking) => total + booking.outstandingAmount,
  );
}

/// Clients derived from the bookings, grouped by phone number.
///
/// Bookings without a phone number are grouped by client name instead.
/// Phone numbers are compared without spaces, dashes or parentheses, and
/// fallback names are compared case-insensitively. Clients are ordered by
/// name, then phone number and group key.
@immutable
class ClientDirectory {
  const ClientDirectory({required this.clients});

  factory ClientDirectory.fromBookings(
    Iterable<Booking> bookings, {
    DateTime? today,
  }) {
    final grouped = <String, List<Booking>>{};
    final displayNames = <String, String>{};
    final displayPhones = <String, String>{};

    for (final booking in bookings) {
      final rawPhone = booking.phoneNumber.trim();
      final normalizedPhone = _normalizePhone(rawPhone);
      final hasPhone = normalizedPhone.isNotEmpty;
      final rawName = booking.customerName.trim();
      final groupKey = hasPhone
          ? 'phone:$normalizedPhone'
          : 'name:${rawName.toLowerCase()}';

      grouped.putIfAbsent(groupKey, () => <Booking>[]).add(booking);
      if (hasPhone) {
        displayPhones.putIfAbsent(groupKey, () => rawPhone);
      }
      if (rawName.isNotEmpty) {
        displayNames.putIfAbsent(groupKey, () => rawName);
      }
    }

    final clients = [
      for (final entry in grouped.entries)
        ClientSummary(
          groupKey: entry.key,
          name: displayNames[entry.key] ?? 'Unnamed client',
          phoneNumber: displayPhones[entry.key] ?? '',
          bookings: List<Booking>.unmodifiable(
            sortBookingsForList(entry.value, today: today),
          ),
        ),
    ]..sort(_compareClients);

    return ClientDirectory(clients: List<ClientSummary>.unmodifiable(clients));
  }

  final List<ClientSummary> clients;

  bool get isEmpty => clients.isEmpty;

  bool get isNotEmpty => clients.isNotEmpty;

  int get totalClients => clients.length;

  int get totalBookings =>
      clients.fold<int>(0, (total, client) => total + client.totalBookings);

  int get totalOutstanding => clients.fold<int>(
    0,
    (total, client) => total + client.outstandingBalance,
  );

  /// Finds the client matching [groupKey], or null when no longer present.
  ClientSummary? findByGroupKey(String groupKey) {
    for (final client in clients) {
      if (client.groupKey == groupKey) return client;
    }
    return null;
  }
}

String _normalizePhone(String phone) {
  final normalized = phone.replaceAll(RegExp(r'[\s\-()]'), '');
  if (normalized.isEmpty || !RegExp(r'\d').hasMatch(normalized)) return '';
  return normalized;
}

int _compareClients(ClientSummary a, ClientSummary b) {
  final byName = a.name.toLowerCase().compareTo(b.name.toLowerCase());
  if (byName != 0) return byName;
  final byPhone = a.phoneNumber.compareTo(b.phoneNumber);
  if (byPhone != 0) return byPhone;
  return a.groupKey.compareTo(b.groupKey);
}
