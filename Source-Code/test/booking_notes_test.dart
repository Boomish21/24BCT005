import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/features/bookings/presentation/booking_details_screen.dart';
import 'package:notifyloop/features/bookings/presentation/booking_form_screen.dart';
import 'package:notifyloop/features/bookings/presentation/edit_booking_screen.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/data/local_booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';
import 'package:shared_preferences/shared_preferences.dart';

DateTime _nextYear(int month, int day) {
  final now = DateTime.now();
  return DateTime(now.year + 1, month, day);
}

Booking _booking({
  String id = 'BK-1001',
  String eventTitle = 'Sharma Wedding Reception',
  String customerName = 'Ananya & Rohit Sharma',
  String phoneNumber = '9876543210',
  DateTime? eventDate,
  int totalAmount = 100000,
  int advanceAmount = 40000,
  DateTime? balanceDueDate,
  List<BookingPayment> payments = const [],
  String notes = '',
}) {
  return Booking(
    id: id,
    eventTitle: eventTitle,
    customerName: customerName,
    phoneNumber: phoneNumber,
    eventDate: eventDate ?? _nextYear(1, 12),
    totalAmount: totalAmount,
    advanceAmount: advanceAmount,
    balanceDueDate: balanceDueDate ?? _nextYear(1, 5),
    payments: payments,
    notes: notes,
  );
}

Future<void> _pumpApp(WidgetTester tester, BookingRepository repository) async {
  await tester.pumpWidget(NotifyloopApp(repository: repository));
  await tester.pumpAndSettle();
}

Future<void> _enterField(WidgetTester tester, Key key, String value) async {
  final field = find.byKey(key);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.enterText(field, value);
  await tester.pump();
}

Future<void> _pickDate(WidgetTester tester, Key key) async {
  final field = find.byKey(key);
  await tester.ensureVisible(field);
  await tester.pumpAndSettle();
  await tester.tap(field);
  await tester.pumpAndSettle();
  await tester.tap(find.text('OK'));
  await tester.pumpAndSettle();
}

Future<void> _tapButton(WidgetTester tester, Key key) async {
  final button = find.byKey(key);
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
  await tester.pumpAndSettle();
}

Future<void> _openBookingsTab(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.event_note_outlined));
  await tester.pumpAndSettle();
}

Future<void> _openBookingDetails(WidgetTester tester) async {
  await _openBookingsTab(tester);
  final booking = find.text('Sharma Wedding Reception');
  await tester.ensureVisible(booking);
  await tester.pumpAndSettle();
  await tester.tap(booking);
  await tester.pumpAndSettle();
  expect(find.byType(BookingDetailsScreen), findsOneWidget);
}

Future<void> _openEditForm(WidgetTester tester) async {
  await _tapButton(tester, BookingDetailsScreen.editButtonKey);
  expect(find.byType(EditBookingScreen), findsOneWidget);
}

String _fieldText(WidgetTester tester, Key key) {
  final field = tester.widget<TextFormField>(find.byKey(key));
  return field.controller!.text;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Booking notes model', () {
    test('defaults to an empty note for older bookings', () {
      final booking = Booking.fromJson({
        'id': 'BK-OLD',
        'eventTitle': 'Legacy Event',
        'customerName': 'Legacy Client',
        'phoneNumber': '9876543210',
        'eventDate': DateTime(2026, 3, 10).toIso8601String(),
        'totalAmount': 100000,
        'advanceAmount': 40000,
      });

      expect(booking.notes, '');
    });

    test('round-trips notes through JSON', () {
      final booking = _booking(notes: 'Setup at 4 PM.\nUse the side entrance.');

      final restored = Booking.fromJson(
        jsonDecode(jsonEncode(booking.toJson())) as Map<String, dynamic>,
      );

      expect(restored.notes, 'Setup at 4 PM.\nUse the side entrance.');
      expect(restored.eventTitle, booking.eventTitle);
      expect(restored.totalAmount, booking.totalAmount);
    });

    test('recordPayment and updateDetails preserve notes unless edited', () {
      final booking = _booking(notes: 'Original note');

      final paid = booking.recordPayment(
        BookingPayment(amount: 10000, date: _nextYear(1, 3)),
      );
      expect(paid.notes, 'Original note');

      final updated = booking.updateDetails(
        eventTitle: 'Updated Event',
        customerName: 'Updated Client',
        phoneNumber: '9123456780',
        eventDate: _nextYear(2, 12),
        totalAmount: 120000,
        balanceDueDate: _nextYear(2, 5),
        notes: 'Updated note',
      );
      expect(updated.notes, 'Updated note');

      final kept = booking.updateDetails(
        eventTitle: 'Updated Event',
        customerName: 'Updated Client',
        phoneNumber: '9123456780',
        eventDate: _nextYear(2, 12),
        totalAmount: 120000,
        balanceDueDate: _nextYear(2, 5),
      );
      expect(kept.notes, 'Original note');
    });

    test(
      'loads legacy stored bookings without notes from local storage',
      () async {
        SharedPreferences.setMockInitialValues({
          LocalBookingRepository.bookingsKey: jsonEncode([
            {
              'id': 'BK-OLD',
              'eventTitle': 'Legacy Event',
              'customerName': 'Legacy Client',
              'phoneNumber': '9876543210',
              'eventDate': DateTime(2026, 3, 10).toIso8601String(),
              'totalAmount': 100000,
              'advanceAmount': 40000,
            },
          ]),
        });
        final preferences = await SharedPreferences.getInstance();
        final repository = LocalBookingRepository(preferences: preferences);

        final loaded = (await repository.fetchBookings()).single;

        expect(loaded.id, 'BK-OLD');
        expect(loaded.notes, '');
      },
    );

    test('persists notes locally across repository instances', () async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final repository = LocalBookingRepository(
        preferences: preferences,
        seedBookings: () => const [],
      );

      await repository.replaceAll([_booking(notes: 'Deliver flowers by 9 AM')]);

      final reopened = LocalBookingRepository(preferences: preferences);
      final loaded = (await reopened.fetchBookings()).single;
      expect(loaded.notes, 'Deliver flowers by 9 AM');
    });
  });

  group('Booking notes in forms and details', () {
    testWidgets('adds optional notes when creating a booking', (tester) async {
      final repository = InMemoryBookingRepository();
      await _pumpApp(tester, repository);

      await tester.tap(find.text('New booking'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingFormScreen), findsOneWidget);
      expect(find.text('Notes (optional)'), findsOneWidget);

      await _enterField(
        tester,
        BookingFormScreen.clientNameFieldKey,
        'Priya Mehta',
      );
      await _enterField(tester, BookingFormScreen.phoneFieldKey, '9876543210');
      await _enterField(
        tester,
        BookingFormScreen.eventNameFieldKey,
        'Mehta Birthday Celebration',
      );
      await _pickDate(tester, BookingFormScreen.eventDateFieldKey);
      await _enterField(tester, BookingFormScreen.totalAmountFieldKey, '85000');
      await _enterField(tester, BookingFormScreen.advancePaidFieldKey, '30000');
      await _pickDate(tester, BookingFormScreen.balanceDueDateFieldKey);
      await _enterField(
        tester,
        BookingFormScreen.notesFieldKey,
        '  Theme: pastel balloons\nSetup at 5 PM  ',
      );
      await _tapButton(tester, BookingFormScreen.saveButtonKey);

      expect(find.byType(BookingFormScreen), findsNothing);

      final saved = (await repository.fetchBookings()).single;
      expect(saved.notes, 'Theme: pastel balloons\nSetup at 5 PM');
      expect(saved.totalAmount, 85000);
      expect(saved.advanceAmount, 30000);
    });

    testWidgets('creates a booking without notes when left blank', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository();
      await _pumpApp(tester, repository);

      await tester.tap(find.text('New booking'));
      await tester.pumpAndSettle();

      await _enterField(
        tester,
        BookingFormScreen.clientNameFieldKey,
        'TechNova Solutions',
      );
      await _enterField(tester, BookingFormScreen.phoneFieldKey, '9988776655');
      await _enterField(
        tester,
        BookingFormScreen.eventNameFieldKey,
        'TechNova Annual Summit',
      );
      await _pickDate(tester, BookingFormScreen.eventDateFieldKey);
      await _enterField(
        tester,
        BookingFormScreen.totalAmountFieldKey,
        '400000',
      );
      await _enterField(
        tester,
        BookingFormScreen.advancePaidFieldKey,
        '400000',
      );
      await _pickDate(tester, BookingFormScreen.balanceDueDateFieldKey);
      await _tapButton(tester, BookingFormScreen.saveButtonKey);

      final saved = (await repository.fetchBookings()).single;
      expect(saved.notes, '');
    });

    testWidgets('shows notes on booking details and hides them when empty', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository(
        initialBookings: [
          _booking(
            notes: 'Client prefers a vegetarian menu.\nParking at rear.',
          ),
          _booking(
            id: 'BK-1002',
            eventTitle: 'Legacy Event',
            customerName: 'Legacy Client',
          ),
        ],
      );
      await _pumpApp(tester, repository);
      await _openBookingDetails(tester);

      expect(find.text('Notes'), findsOneWidget);
      final notes = tester.widget<Text>(
        find.byKey(BookingDetailsScreen.notesKey),
      );
      expect(notes.data, 'Client prefers a vegetarian menu.\nParking at rear.');

      await tester.pageBack();
      await tester.pumpAndSettle();

      final legacy = find.text('Legacy Event');
      await tester.ensureVisible(legacy);
      await tester.pumpAndSettle();
      await tester.tap(legacy);
      await tester.pumpAndSettle();

      expect(find.byType(BookingDetailsScreen), findsOneWidget);
      expect(find.byKey(BookingDetailsScreen.notesKey), findsNothing);
      expect(find.text('Notes'), findsNothing);
    });

    testWidgets('edits, clears and keeps notes while preserving payments', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository(
        initialBookings: [
          _booking(
            notes: 'Original note',
            payments: [
              BookingPayment(
                amount: 40000,
                date: _nextYear(1, 2),
                notes: 'UPI transfer',
              ),
            ],
          ),
        ],
      );
      await _pumpApp(tester, repository);
      await _openBookingDetails(tester);

      expect(
        tester.widget<Text>(find.byKey(BookingDetailsScreen.notesKey)).data,
        'Original note',
      );

      await _openEditForm(tester);
      expect(
        _fieldText(tester, EditBookingScreen.notesFieldKey),
        'Original note',
      );

      await _enterField(
        tester,
        EditBookingScreen.notesFieldKey,
        'Bring extra chairs. Arrive by 3 PM.',
      );
      await _tapButton(tester, EditBookingScreen.saveButtonKey);

      expect(find.byType(BookingDetailsScreen), findsOneWidget);
      expect(
        tester.widget<Text>(find.byKey(BookingDetailsScreen.notesKey)).data,
        'Bring extra chairs. Arrive by 3 PM.',
      );
      expect(find.text('UPI transfer'), findsOneWidget);

      var stored = (await repository.fetchBookings()).single;
      expect(stored.notes, 'Bring extra chairs. Arrive by 3 PM.');
      expect(stored.payments, hasLength(1));
      expect(stored.payments.single.notes, 'UPI transfer');

      // Clearing the note removes it from storage and hides the section.
      await _openEditForm(tester);
      await _enterField(tester, EditBookingScreen.notesFieldKey, '   ');
      await _tapButton(tester, EditBookingScreen.saveButtonKey);

      expect(find.byType(BookingDetailsScreen), findsOneWidget);
      expect(find.byKey(BookingDetailsScreen.notesKey), findsNothing);
      expect(find.text('Notes'), findsNothing);

      stored = (await repository.fetchBookings()).single;
      expect(stored.notes, '');
      expect(stored.payments, hasLength(1));
    });

    testWidgets('editing a legacy booking starts with an empty note', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository(
        initialBookings: [_booking()],
      );
      await _pumpApp(tester, repository);
      await _openBookingDetails(tester);

      expect(find.byKey(BookingDetailsScreen.notesKey), findsNothing);

      await _openEditForm(tester);
      expect(_fieldText(tester, EditBookingScreen.notesFieldKey), '');

      await _enterField(
        tester,
        EditBookingScreen.notesFieldKey,
        'Added during edit',
      );
      await _tapButton(tester, EditBookingScreen.saveButtonKey);

      expect(
        tester.widget<Text>(find.byKey(BookingDetailsScreen.notesKey)).data,
        'Added during edit',
      );
      expect(
        (await repository.fetchBookings()).single.notes,
        'Added during edit',
      );
    });
  });
}
