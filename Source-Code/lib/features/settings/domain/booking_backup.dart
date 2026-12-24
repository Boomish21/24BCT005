import 'dart:convert';

import '../../dashboard/domain/booking.dart';

/// Identifies a Notifyloop JSON backup file.
const String bookingBackupFormat = 'notifyloop_backup';

/// Current schema version for Notifyloop JSON backups.
const int bookingBackupVersion = 1;

/// Encodes all [bookings] (including payments, notes and categories) as a
/// pretty-printed JSON backup document.
String buildBookingsBackupJson(
  Iterable<Booking> bookings, {
  DateTime? createdAt,
}) {
  final payload = <String, dynamic>{
    'format': bookingBackupFormat,
    'version': bookingBackupVersion,
    'createdAt': (createdAt ?? DateTime.now()).toIso8601String(),
    'bookings': bookings.map((booking) => booking.toJson()).toList(),
  };
  return const JsonEncoder.withIndent('  ').convert(payload);
}

/// Parses and validates a JSON backup document produced by
/// [buildBookingsBackupJson].
///
/// Throws a [FormatException] if the file is not valid JSON, has an unexpected
/// format/version, or contains an invalid booking entry.
List<Booking> parseBookingsBackupJson(String raw) {
  final Object? decoded;
  try {
    decoded = jsonDecode(raw);
  } catch (_) {
    throw const FormatException('Backup file is not valid JSON.');
  }

  if (decoded is! Map<String, dynamic>) {
    throw const FormatException('Backup file has an invalid format.');
  }
  if (decoded['format'] != bookingBackupFormat) {
    throw const FormatException('This file is not a Notifyloop backup.');
  }
  final version = decoded['version'];
  if (version is! int || version != bookingBackupVersion) {
    throw const FormatException('Unsupported backup version.');
  }
  final items = decoded['bookings'];
  if (items is! List<dynamic>) {
    throw const FormatException('Backup file is missing the bookings list.');
  }

  final bookings = <Booking>[];
  for (var i = 0; i < items.length; i++) {
    final item = items[i];
    if (item is! Map<String, dynamic>) {
      throw FormatException('Booking entry #${i + 1} is invalid.');
    }
    try {
      bookings.add(Booking.fromJson(item));
    } catch (_) {
      throw FormatException('Booking entry #${i + 1} could not be read.');
    }
  }
  return List.unmodifiable(bookings);
}

/// Returns a descriptive filename for a bookings JSON backup file.
String bookingsBackupFileName([DateTime? now]) {
  final date = now ?? DateTime.now();
  final year = date.year.toString().padLeft(4, '0');
  final month = date.month.toString().padLeft(2, '0');
  final day = date.day.toString().padLeft(2, '0');
  return 'notifyloop_backup_$year-$month-$day.json';
}
