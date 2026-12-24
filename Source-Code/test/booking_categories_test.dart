import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/features/bookings/presentation/booking_details_screen.dart';
import 'package:notifyloop/features/bookings/presentation/booking_form_screen.dart';
import 'package:notifyloop/features/bookings/presentation/edit_booking_screen.dart';
import 'package:notifyloop/features/bookings/presentation/widgets/booking_card.dart';
import 'package:notifyloop/features/bookings/presentation/widgets/event_category_tag.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/data/local_booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';
import 'package:notifyloop/features/dashboard/presentation/widgets/upcoming_event_card.dart';
import 'package:shared_preferences/shared_preferences.dart';

DateTime _nextYear(int month, int day) {
  final now = DateTime.now();
  return DateTime(now.year + 1, month, day);
}

Booking _booking({
  String id = 'BK-2001',
  String eventTitle = 'Sharma Wedding Reception',
  String customerName = 'Ananya & Rohit Sharma',
  String phoneNumber = '9876543210',
  DateTime? eventDate,
  int totalAmount = 100000,
  int advanceAmount = 40000,
  DateTime? balanceDueDate,
  List<BookingPayment> payments = const [],
  String notes = '',
  EventCategory category = EventCategory.other,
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
    category: category,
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

Future<void> _selectCategory(
  WidgetTester tester,
  Key fieldKey,
  EventCategory category,
) async {
  final dropdown = find.byKey(fieldKey);
  await tester.ensureVisible(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(dropdown);
  await tester.pumpAndSettle();
  await tester.tap(find.text(category.label).last);
  await tester.pumpAndSettle();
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

Future<void> _openBookingDetails(
  WidgetTester tester,
  String eventTitle,
) async {
  await _openBookingsTab(tester);
  final booking = find.text(eventTitle);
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('EventCategory model', () {
    test('includes Wedding, Birthday, Corporate, Festival and Other', () {
      expect(
        EventCategory.values.map((category) => category.label).toList(),
        ['Wedding', 'Birthday', 'Corporate', 'Festival', 'Other'],
      );
    });

    test('defaults to Other for legacy or unknown JSON values', () {
      final legacy = Booking.fromJson({
        'id': 'BK-OLD',
        'eventTitle': 'Legacy Event',
        'customerName': 'Legacy Client',
        'phoneNumber': '9876543210',
        'eventDate': DateTime(2026, 3, 10).toIso8601String(),
        'totalAmount': 100000,
        'advanceAmount': 40000,
      });
      expect(legacy.category, EventCategory.other);

      final nullCategory = Booking.fromJson({
        'id': 'BK-NULL',
        'eventTitle': 'Null Category Event',
        'customerName': 'Client',
        'phoneNumber': '9876543210',
        'eventDate': DateTime(2026, 3, 10).toIso8601String(),
        'totalAmount': 100000,
        'advanceAmount': 40000,
        'category': null,
      });
      expect(nullCategory.category, EventCategory.other);

      expect(EventCategory.fromJson('unknown_type'), EventCategory.other);
      expect(EventCategory.fromJson('Festival'), EventCategory.festival);
      expect(EventCategory.fromJson('corporate'), EventCategory.corporate);
    });

    test('round-trips every category through JSON', () {
      for (final category in EventCategory.values) {
        final booking = _booking(category: category);
        final restored = Booking.fromJson(
          jsonDecode(jsonEncode(booking.toJson())) as Map<String, dynamic>,
        );
        expect(restored.category, category);
      }
    });

    test('recordPayment and updateDetails preserve category unless edited', () {
      final booking = _booking(category: EventCategory.festival);

      final paid = booking.recordPayment(
        BookingPayment(amount: 10000, date: _nextYear(1, 3)),
      );
      expect(paid.category, EventCategory.festival);

      final kept = booking.updateDetails(
        eventTitle: 'Updated Event',
        customerName: 'Updated Client',
        phoneNumber: '9123456780',
        eventDate: _nextYear(2, 12),
        totalAmount: 120000,
        balanceDueDate: _nextYear(2, 5),
      );
      expect(kept.category, EventCategory.festival);

      final updated = booking.updateDetails(
        eventTitle: 'Updated Event',
        customerName: 'Updated Client',
        phoneNumber: '9123456780',
        eventDate: _nextYear(2, 12),
        totalAmount: 120000,
        balanceDueDate: _nextYear(2, 5),
        category: EventCategory.corporate,
      );
      expect(updated.category, EventCategory.corporate);
    });

    test(
      'persists categories locally and defaults legacy bookings to Other',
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

        final legacy = (await repository.fetchBookings()).single;
        expect(legacy.category, EventCategory.other);

        await repository.replaceAll([
          legacy,
          _booking(id: 'BK-NEW', category: EventCategory.festival),
        ]);

        final reopened = LocalBookingRepository(preferences: preferences);
        final loaded = await reopened.fetchBookings();
        expect(loaded.first.category, EventCategory.other);
        expect(loaded.last.category, EventCategory.festival);
      },
    );
  });

  group('Event categories in forms, cards and details', () {
    testWidgets('selects and saves a category when creating a booking', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository();
      await _pumpApp(tester, repository);

      await tester.tap(find.text('New booking'));
      await tester.pumpAndSettle();
      expect(find.byType(BookingFormScreen), findsOneWidget);
      expect(find.text('Event category'), findsOneWidget);

      await _enterField(
        tester,
        BookingFormScreen.clientNameFieldKey,
        'Meera Nair',
      );
      await _enterField(tester, BookingFormScreen.phoneFieldKey, '9876543210');
      await _enterField(
        tester,
        BookingFormScreen.eventNameFieldKey,
        'Onam Cultural Night',
      );
      await _selectCategory(
        tester,
        BookingFormScreen.categoryFieldKey,
        EventCategory.festival,
      );
      await _pickDate(tester, BookingFormScreen.eventDateFieldKey);
      await _enterField(tester, BookingFormScreen.totalAmountFieldKey, '95000');
      await _enterField(tester, BookingFormScreen.advancePaidFieldKey, '25000');
      await _pickDate(tester, BookingFormScreen.balanceDueDateFieldKey);
      await _tapButton(tester, BookingFormScreen.saveButtonKey);

      expect(find.byType(BookingFormScreen), findsNothing);

      final saved = (await repository.fetchBookings()).single;
      expect(saved.category, EventCategory.festival);

      // Visible on the dashboard upcoming event card.
      final upcomingCard = find.byType(UpcomingEventCard);
      expect(upcomingCard, findsOneWidget);
      expect(
        find.descendant(of: upcomingCard, matching: find.text('Festival')),
        findsOneWidget,
      );

      // Visible on the bookings list card.
      await _openBookingsTab(tester);
      final bookingCard = find.byType(BookingCard);
      expect(bookingCard, findsOneWidget);
      expect(
        find.descendant(of: bookingCard, matching: find.text('Festival')),
        findsOneWidget,
      );
    });

    testWidgets('shows category on booking details including legacy Other', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository(
        initialBookings: [
          _booking(
            id: 'BK-1',
            eventTitle: 'TechNova Annual Summit',
            customerName: 'TechNova Solutions',
            category: EventCategory.corporate,
          ),
          _booking(
            id: 'BK-2',
            eventTitle: 'Legacy Event',
            customerName: 'Legacy Client',
          ),
        ],
      );
      await _pumpApp(tester, repository);
      await _openBookingDetails(tester, 'TechNova Annual Summit');

      final corporateTag = tester.widget<EventCategoryTag>(
        find.byKey(BookingDetailsScreen.categoryKey),
      );
      expect(corporateTag.category, EventCategory.corporate);
      expect(find.text('Corporate'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      final legacy = find.text('Legacy Event');
      await tester.ensureVisible(legacy);
      await tester.pumpAndSettle();
      await tester.tap(legacy);
      await tester.pumpAndSettle();

      final legacyTag = tester.widget<EventCategoryTag>(
        find.byKey(BookingDetailsScreen.categoryKey),
      );
      expect(legacyTag.category, EventCategory.other);
      expect(find.text('Other'), findsOneWidget);
    });

    testWidgets('edits booking category while preserving notes and payments', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository(
        initialBookings: [
          _booking(
            category: EventCategory.birthday,
            notes: 'Keep this note',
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
      await _openBookingDetails(tester, 'Sharma Wedding Reception');

      expect(
        tester
            .widget<EventCategoryTag>(
              find.byKey(BookingDetailsScreen.categoryKey),
            )
            .category,
        EventCategory.birthday,
      );

      await _openEditForm(tester);
      await _selectCategory(
        tester,
        EditBookingScreen.categoryFieldKey,
        EventCategory.wedding,
      );
      await _tapButton(tester, EditBookingScreen.saveButtonKey);

      expect(find.byType(BookingDetailsScreen), findsOneWidget);
      expect(
        tester
            .widget<EventCategoryTag>(
              find.byKey(BookingDetailsScreen.categoryKey),
            )
            .category,
        EventCategory.wedding,
      );
      expect(find.text('Keep this note'), findsOneWidget);
      expect(find.text('UPI transfer'), findsOneWidget);

      final stored = (await repository.fetchBookings()).single;
      expect(stored.category, EventCategory.wedding);
      expect(stored.notes, 'Keep this note');
      expect(stored.payments, hasLength(1));

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byType(BookingCard),
          matching: find.text('Wedding'),
        ),
        findsOneWidget,
      );
    });
  });
}
