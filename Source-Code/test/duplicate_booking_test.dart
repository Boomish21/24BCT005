import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/features/bookings/presentation/booking_details_screen.dart';
import 'package:notifyloop/features/bookings/presentation/booking_form_screen.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';

Booking _originalBooking() {
  final now = DateTime.now();
  return Booking(
    id: 'BK-1042',
    eventTitle: 'Sharma Wedding Reception',
    customerName: 'Ananya & Rohit Sharma',
    phoneNumber: '9876543210',
    eventDate: DateTime(now.year + 1, 1, 12),
    balanceDueDate: DateTime(now.year + 1, 1, 5),
    totalAmount: 250000,
    advanceAmount: 75000,
    category: EventCategory.wedding,
    notes: 'Stage setup at 4 PM.',
    payments: [
      BookingPayment(
        amount: 75000,
        date: DateTime(now.year, now.month, now.day),
        notes: 'Initial advance',
      ),
    ],
  );
}

Future<void> _openBookingDetails(
  WidgetTester tester,
  BookingRepository repository,
) async {
  await tester.pumpWidget(NotifyloopApp(repository: repository));
  await tester.pumpAndSettle();

  await tester.tap(find.byIcon(Icons.event_note_outlined));
  await tester.pumpAndSettle();

  final card = find.text('Sharma Wedding Reception');
  await tester.ensureVisible(card);
  await tester.pumpAndSettle();
  await tester.tap(card);
  await tester.pumpAndSettle();
  expect(find.byType(BookingDetailsScreen), findsOneWidget);
}

String _fieldText(WidgetTester tester, Key key) {
  final field = tester.widget<TextFormField>(find.byKey(key));
  return field.controller!.text;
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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('duplicates booking without copying ID, dates or payments', (
    tester,
  ) async {
    final original = _originalBooking();
    final repository = InMemoryBookingRepository(initialBookings: [original]);
    await _openBookingDetails(tester, repository);

    await _tapButton(tester, BookingDetailsScreen.duplicateButtonKey);
    expect(find.byType(BookingFormScreen), findsOneWidget);
    expect(find.text('New booking'), findsOneWidget);

    // Prefilled details copied from the original.
    expect(
      _fieldText(tester, BookingFormScreen.clientNameFieldKey),
      'Ananya & Rohit Sharma',
    );
    expect(
      _fieldText(tester, BookingFormScreen.phoneFieldKey),
      '9876543210',
    );
    expect(
      _fieldText(tester, BookingFormScreen.eventNameFieldKey),
      'Sharma Wedding Reception',
    );
    expect(
      _fieldText(tester, BookingFormScreen.totalAmountFieldKey),
      '250000',
    );
    expect(
      _fieldText(tester, BookingFormScreen.notesFieldKey),
      'Stage setup at 4 PM.',
    );

    // Category copied from the original.
    final categoryField = tester.widget<DropdownButtonFormField<EventCategory>>(
      find.byKey(BookingFormScreen.categoryFieldKey),
    );
    expect(categoryField.initialValue, EventCategory.wedding);

    // Advance reset to 0 and dates left blank.
    expect(_fieldText(tester, BookingFormScreen.advancePaidFieldKey), '0');
    expect(_fieldText(tester, BookingFormScreen.eventDateFieldKey), '');
    expect(_fieldText(tester, BookingFormScreen.balanceDueDateFieldKey), '');

    // Saving without new dates fails validation.
    await _tapButton(tester, BookingFormScreen.saveButtonKey);
    expect(find.text('Select the event date'), findsOneWidget);
    expect(find.text('Select the balance due date'), findsOneWidget);
    expect(await repository.fetchBookings(), hasLength(1));

    // Selecting new dates allows saving the duplicate booking.
    await _pickDate(tester, BookingFormScreen.eventDateFieldKey);
    await _pickDate(tester, BookingFormScreen.balanceDueDateFieldKey);
    await _tapButton(tester, BookingFormScreen.saveButtonKey);

    expect(find.byType(BookingFormScreen), findsNothing);
    expect(find.text('Booking duplicated.'), findsOneWidget);

    final bookings = await repository.fetchBookings();
    expect(bookings, hasLength(2));

    final duplicate = bookings.firstWhere((item) => item.id != original.id);
    expect(duplicate.id, isNot(original.id));
    expect(duplicate.customerName, original.customerName);
    expect(duplicate.phoneNumber, original.phoneNumber);
    expect(duplicate.eventTitle, original.eventTitle);
    expect(duplicate.totalAmount, original.totalAmount);
    expect(duplicate.category, EventCategory.wedding);
    expect(duplicate.notes, original.notes);
    expect(duplicate.advanceAmount, 0);
    expect(duplicate.payments, isEmpty);

    // Original booking and its payment history remain unchanged.
    final reloadedOriginal = bookings.firstWhere(
      (item) => item.id == original.id,
    );
    expect(reloadedOriginal.advanceAmount, 75000);
    expect(reloadedOriginal.payments, hasLength(1));
  });

  testWidgets('Duplicate button lays out without overflow on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repository = InMemoryBookingRepository(
      initialBookings: [_originalBooking()],
    );
    await _openBookingDetails(tester, repository);

    expect(
      find.byKey(BookingDetailsScreen.duplicateButtonKey),
      findsOneWidget,
    );
    expect(find.text('Duplicate'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
