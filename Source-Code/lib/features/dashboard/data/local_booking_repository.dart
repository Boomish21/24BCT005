import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../domain/booking.dart';
import 'booking_repository.dart';
import 'sample_bookings.dart';

/// Booking repository backed by on-device persistent storage.
///
/// Uses [SharedPreferences], which is available on Android, web and desktop.
/// On the very first launch (no stored value yet) the [seedBookings] are saved
/// once. Later launches always read the stored list, even when the user has
/// cleared it, so sample bookings are never duplicated or restored.
class LocalBookingRepository implements BookingRepository {
  LocalBookingRepository({
    required this.preferences,
    List<Booking> Function()? seedBookings,
  }) : _seedBookings = seedBookings ?? sampleBookings;

  /// Storage key for the JSON-encoded bookings list.
  static const bookingsKey = 'notifyloop.bookings.v1';

  final SharedPreferences preferences;
  final List<Booking> Function() _seedBookings;

  /// Opens the persistent repository using the app's shared preferences.
  static Future<LocalBookingRepository> open({
    List<Booking> Function()? seedBookings,
  }) async {
    final preferences = await SharedPreferences.getInstance();
    return LocalBookingRepository(
      preferences: preferences,
      seedBookings: seedBookings,
    );
  }

  @override
  Future<List<Booking>> fetchBookings() async {
    final stored = preferences.getString(bookingsKey);
    if (stored == null) {
      final seeded = List<Booking>.of(_seedBookings());
      await _write(seeded);
      return List.unmodifiable(seeded);
    }
    return List.unmodifiable(_decode(stored));
  }

  @override
  Future<void> replaceAll(List<Booking> bookings) async {
    await _write(bookings);
  }

  Future<void> _write(List<Booking> bookings) async {
    final encoded = jsonEncode(
      bookings.map((booking) => booking.toJson()).toList(growable: false),
    );
    final saved = await preferences.setString(bookingsKey, encoded);
    if (!saved) {
      throw StateError('Could not save bookings to local storage');
    }
  }

  List<Booking> _decode(String raw) {
    final decoded = jsonDecode(raw);
    if (decoded is! List) {
      throw const FormatException('Stored bookings must be a JSON list');
    }
    return decoded
        .map((item) {
          if (item is! Map<String, dynamic>) {
            throw const FormatException('Stored booking must be a JSON object');
          }
          return Booking.fromJson(item);
        })
        .toList(growable: false);
  }
}
