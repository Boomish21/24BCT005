import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';
import 'package:notifyloop/features/dashboard/presentation/dashboard_screen.dart';
import 'package:notifyloop/features/settings/data/booking_backup_service.dart';
import 'package:notifyloop/features/settings/domain/booking_backup.dart';
import 'package:notifyloop/features/settings/presentation/settings_screen.dart';

class _FakeBackupService implements BookingBackupService {
  _FakeBackupService({this.pickedJson});

  String? pickedJson;
  String? exportedFileName;
  String? exportedJsonContent;
  int exportCallCount = 0;

  @override
  Future<void> exportBackup({
    required String fileName,
    required String jsonContent,
  }) async {
    exportCallCount++;
    exportedFileName = fileName;
    exportedJsonContent = jsonContent;
  }

  @override
  Future<String?> pickBackupJson() async => pickedJson;
}

Booking _booking({
  String id = 'BK-1042',
  String eventTitle = 'Sharma Wedding Reception',
  String customerName = 'Ananya & Rohit Sharma',
  String notes = 'Setup at 4 PM.',
  EventCategory category = EventCategory.wedding,
}) {
  return Booking(
    id: id,
    eventTitle: eventTitle,
    customerName: customerName,
    phoneNumber: '9876543210',
    eventDate: DateTime(2026, 12, 29),
    balanceDueDate: DateTime(2026, 12, 22),
    totalAmount: 250000,
    advanceAmount: 75000,
    notes: notes,
    category: category,
    payments: [
      BookingPayment(
        amount: 75000,
        date: DateTime(2026, 12, 1),
        notes: 'UPI advance',
      ),
    ],
  );
}

Future<void> _openSettings(
  WidgetTester tester,
  BookingRepository repository,
  BookingBackupService backupService,
) async {
  await tester.pumpWidget(
    NotifyloopApp(repository: repository, backupService: backupService),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(DashboardScreen.settingsButtonKey));
  await tester.pumpAndSettle();
  expect(find.byType(SettingsScreen), findsOneWidget);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Booking backup JSON', () {
    test('round-trips bookings with payments, notes and category', () {
      final json = buildBookingsBackupJson(
        [_booking()],
        createdAt: DateTime(2026, 12, 24),
      );
      final restored = parseBookingsBackupJson(json);

      expect(restored, hasLength(1));
      final booking = restored.single;
      expect(booking.id, 'BK-1042');
      expect(booking.category, EventCategory.wedding);
      expect(booking.notes, 'Setup at 4 PM.');
      expect(booking.payments, hasLength(1));
      expect(booking.payments.single.amount, 75000);
      expect(booking.payments.single.notes, 'UPI advance');
    });

    test('rejects invalid JSON, wrong format and bad booking entries', () {
      expect(() => parseBookingsBackupJson('not json'), throwsFormatException);
      expect(
        () => parseBookingsBackupJson(jsonEncode({'format': 'other'})),
        throwsFormatException,
      );
      expect(
        () => parseBookingsBackupJson(
          jsonEncode({
            'format': bookingBackupFormat,
            'version': 99,
            'bookings': [],
          }),
        ),
        throwsFormatException,
      );
      expect(
        () => parseBookingsBackupJson(
          jsonEncode({
            'format': bookingBackupFormat,
            'version': bookingBackupVersion,
            'bookings': [{'id': 'BK-BAD'}],
          }),
        ),
        throwsFormatException,
      );
    });

    test('builds filename with ISO date', () {
      expect(
        bookingsBackupFileName(DateTime(2026, 12, 25)),
        'notifyloop_backup_2026-12-25.json',
      );
    });
  });

  group('Backup & Restore in Settings', () {
    testWidgets('exports a JSON backup file via backup service', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository(
        initialBookings: [_booking()],
      );
      final backupService = _FakeBackupService();

      await _openSettings(tester, repository, backupService);

      final button = find.byKey(SettingsScreen.backupBookingsButtonKey);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(backupService.exportCallCount, 1);
      expect(backupService.exportedFileName, endsWith('.json'));
      final restored = parseBookingsBackupJson(
        backupService.exportedJsonContent!,
      );
      expect(restored.single.id, 'BK-1042');
      expect(restored.single.category, EventCategory.wedding);
    });

    testWidgets('confirms before replacing bookings during restore', (
      tester,
    ) async {
      final existing = _booking(id: 'BK-OLD', eventTitle: 'Old Event');
      final incoming = _booking(
        id: 'BK-NEW',
        eventTitle: 'Restored Event',
        category: EventCategory.festival,
        notes: 'From backup',
      );
      final repository = InMemoryBookingRepository(
        initialBookings: [existing],
      );
      final backupService = _FakeBackupService(
        pickedJson: buildBookingsBackupJson([incoming]),
      );

      await _openSettings(tester, repository, backupService);

      final restoreButton = find.byKey(SettingsScreen.restoreBackupButtonKey);
      await tester.ensureVisible(restoreButton);
      await tester.tap(restoreButton);
      await tester.pumpAndSettle();

      expect(find.text('Replace existing bookings?'), findsOneWidget);

      // Cancel keeps existing bookings.
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect((await repository.fetchBookings()).single.id, 'BK-OLD');

      // Confirm replaces existing bookings.
      await tester.tap(restoreButton);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Restore'));
      await tester.pumpAndSettle();

      final bookings = await repository.fetchBookings();
      expect(bookings, hasLength(1));
      expect(bookings.single.id, 'BK-NEW');
      expect(bookings.single.category, EventCategory.festival);
      expect(bookings.single.notes, 'From backup');
      expect(find.text('Restored 1 booking.'), findsOneWidget);
    });

    testWidgets('shows validation error and keeps data for invalid backup', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository(
        initialBookings: [_booking(id: 'BK-KEEP')],
      );
      final backupService = _FakeBackupService(pickedJson: '{bad json');

      await _openSettings(tester, repository, backupService);

      final restoreButton = find.byKey(SettingsScreen.restoreBackupButtonKey);
      await tester.ensureVisible(restoreButton);
      await tester.tap(restoreButton);
      await tester.pumpAndSettle();

      expect(find.text('Backup file is not valid JSON.'), findsOneWidget);
      expect(find.text('Replace existing bookings?'), findsNothing);
      expect((await repository.fetchBookings()).single.id, 'BK-KEEP');
    });
  });
}
