import 'package:flutter_test/flutter_test.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';
import 'package:notifyloop/features/dashboard/presentation/dashboard_screen.dart';
import 'package:notifyloop/features/settings/data/booking_export_service.dart';
import 'package:notifyloop/features/settings/domain/booking_csv_exporter.dart';
import 'package:notifyloop/features/settings/presentation/settings_screen.dart';

class _FakeExportService implements BookingExportService {
  _FakeExportService({this.shouldThrow = false});

  final bool shouldThrow;
  String? lastFileName;
  String? lastCsvContent;
  int callCount = 0;

  @override
  Future<void> exportCsv({
    required String fileName,
    required String csvContent,
  }) async {
    callCount++;
    if (shouldThrow) {
      throw StateError('Export failed');
    }
    lastFileName = fileName;
    lastCsvContent = csvContent;
  }
}

Booking _booking({
  String id = 'BK-1042',
  String customerName = 'Ananya & Rohit Sharma',
  String eventTitle = 'Sharma Wedding Reception',
  DateTime? eventDate,
  int totalAmount = 250000,
  int advanceAmount = 75000,
  DateTime? balanceDueDate,
}) {
  return Booking(
    id: id,
    customerName: customerName,
    eventTitle: eventTitle,
    eventDate: eventDate ?? DateTime(2026, 12, 29),
    totalAmount: totalAmount,
    advanceAmount: advanceAmount,
    balanceDueDate: balanceDueDate ?? DateTime(2026, 12, 22),
  );
}

Future<void> _openSettings(
  WidgetTester tester,
  BookingRepository repository,
  BookingExportService exportService,
) async {
  await tester.pumpWidget(
    NotifyloopApp(repository: repository, exportService: exportService),
  );
  await tester.pumpAndSettle();

  await tester.tap(find.byKey(DashboardScreen.settingsButtonKey));
  await tester.pumpAndSettle();
  expect(find.byType(SettingsScreen), findsOneWidget);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('buildBookingsCsv', () {
    test('includes expected header and booking columns', () {
      final csv = buildBookingsCsv([_booking()]);
      final lines = csv.split('\r\n');

      expect(lines, hasLength(2));
      expect(
        lines[0],
        'Booking ID,Client Name,Event Name,Event Date,'
        'Total Amount,Amount Paid,Outstanding Balance,Due Date',
      );
      expect(
        lines[1],
        'BK-1042,Ananya & Rohit Sharma,Sharma Wedding Reception,'
        '2026-12-29,250000,75000,175000,2026-12-22',
      );
    });

    test('escapes commas, quotes and newlines per RFC 4180', () {
      final csv = buildBookingsCsv([
        _booking(
          id: 'BK-9001',
          customerName: 'Rao, "Priya"',
          eventTitle: 'Gala Night\nPhase 1',
          eventDate: DateTime(2027, 1, 5),
          totalAmount: 50000,
          advanceAmount: 50000,
          balanceDueDate: DateTime(2027, 1, 1),
        ),
      ]);

      final expectedRow =
          'BK-9001,"Rao, ""Priya""","Gala Night\nPhase 1",'
          '2027-01-05,50000,50000,0,2027-01-01';
      expect(csv.endsWith(expectedRow), isTrue);
    });

    test('builds filename with ISO date', () {
      expect(
        bookingsExportFileName(DateTime(2026, 3, 7)),
        'notifyloop_bookings_2026-03-07.csv',
      );
    });
  });

  group('Export Bookings in Settings', () {
    testWidgets('exports CSV via export service when bookings exist', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository(
        initialBookings: [_booking()],
      );
      final exportService = _FakeExportService();

      await _openSettings(tester, repository, exportService);

      final button = find.byKey(SettingsScreen.exportBookingsButtonKey);
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
      expect(find.text('Export Bookings'), findsOneWidget);

      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(exportService.callCount, 1);
      expect(exportService.lastFileName, startsWith('notifyloop_bookings_'));
      expect(exportService.lastFileName, endsWith('.csv'));
      expect(exportService.lastCsvContent, contains('BK-1042'));
      expect(exportService.lastCsvContent, contains('Sharma Wedding Reception'));
      expect(exportService.lastCsvContent, contains('175000'));
    });

    testWidgets('shows a message when there are no bookings to export', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository();
      final exportService = _FakeExportService();

      await _openSettings(tester, repository, exportService);

      final button = find.byKey(SettingsScreen.exportBookingsButtonKey);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(exportService.callCount, 0);
      expect(find.text('No bookings to export yet.'), findsOneWidget);
    });

    testWidgets('shows an error snackbar when export fails', (tester) async {
      final repository = InMemoryBookingRepository(
        initialBookings: [_booking()],
      );
      final exportService = _FakeExportService(shouldThrow: true);

      await _openSettings(tester, repository, exportService);

      final button = find.byKey(SettingsScreen.exportBookingsButtonKey);
      await tester.ensureVisible(button);
      await tester.tap(button);
      await tester.pumpAndSettle();

      expect(exportService.callCount, 1);
      expect(
        find.text("Couldn't export your bookings. Please try again."),
        findsOneWidget,
      );
    });
  });
}
