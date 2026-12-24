import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/core/formatters/formatters.dart';
import 'package:notifyloop/features/bookings/presentation/booking_details_screen.dart';
import 'package:notifyloop/features/bookings/presentation/widgets/booking_card.dart';
import 'package:notifyloop/features/clients/presentation/client_bookings_screen.dart';
import 'package:notifyloop/features/clients/presentation/clients_screen.dart';
import 'package:notifyloop/features/clients/presentation/widgets/client_summary_card.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';

DateTime _dayOffset(int days) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + days);
}

Booking _booking({
  required String id,
  required String eventTitle,
  required String customerName,
  required String phoneNumber,
  required DateTime eventDate,
  int? balanceDueDateOffset,
  required int totalAmount,
  required int advanceAmount,
}) {
  return Booking(
    id: id,
    eventTitle: eventTitle,
    customerName: customerName,
    phoneNumber: phoneNumber,
    eventDate: eventDate,
    balanceDueDate: balanceDueDateOffset == null
        ? null
        : _dayOffset(balanceDueDateOffset),
    totalAmount: totalAmount,
    advanceAmount: advanceAmount,
  );
}

List<Booking> _bookings() {
  return [
    _booking(
      id: 'BK-3001',
      eventTitle: 'Sharma Wedding Reception',
      customerName: 'Ananya & Rohit Sharma',
      phoneNumber: '98765 43210',
      eventDate: _dayOffset(5),
      balanceDueDateOffset: 12,
      totalAmount: 250000,
      advanceAmount: 75000,
    ),
    _booking(
      id: 'BK-3002',
      eventTitle: 'Sharma Sangeet Night',
      customerName: 'Ananya Sharma',
      phoneNumber: '98765-43210',
      eventDate: _dayOffset(9),
      balanceDueDateOffset: 14,
      totalAmount: 100000,
      advanceAmount: 60000,
    ),
    _booking(
      id: 'BK-3003',
      eventTitle: 'TechNova Annual Summit',
      customerName: 'TechNova Solutions',
      phoneNumber: '99999 11111',
      eventDate: _dayOffset(3),
      balanceDueDateOffset: 10,
      totalAmount: 400000,
      advanceAmount: 150000,
    ),
    _booking(
      id: 'BK-3004',
      eventTitle: 'Mehta Birthday Celebration',
      customerName: 'Priya Mehta',
      phoneNumber: '',
      eventDate: _dayOffset(-2),
      balanceDueDateOffset: 2,
      totalAmount: 85000,
      advanceAmount: 30000,
    ),
    _booking(
      id: 'BK-3005',
      eventTitle: 'Mehta Family Dinner',
      customerName: 'priya mehta',
      phoneNumber: '   ',
      eventDate: _dayOffset(7),
      balanceDueDateOffset: 15,
      totalAmount: 50000,
      advanceAmount: 50000,
    ),
    _booking(
      id: 'BK-3006',
      eventTitle: 'Kapoor Engagement Ceremony',
      customerName: 'Neha & Arjun Kapoor',
      phoneNumber: '',
      eventDate: _dayOffset(2),
      balanceDueDateOffset: 8,
      totalAmount: 150000,
      advanceAmount: 150000,
    ),
  ];
}

InMemoryBookingRepository _repository() {
  return InMemoryBookingRepository(initialBookings: _bookings());
}

class _FlakyClientsRepository implements BookingRepository {
  _FlakyClientsRepository(this._initial);

  final List<Booking> _initial;
  int _calls = 0;

  @override
  Future<List<Booking>> fetchBookings() async {
    _calls++;
    if (_calls == 2) {
      throw StateError('Temporary failure');
    }
    return List.unmodifiable(_initial);
  }

  @override
  Future<void> replaceAll(List<Booking> bookings) async {}
}

Future<void> _pumpApp(WidgetTester tester, BookingRepository repository) async {
  await tester.pumpWidget(NotifyloopApp(repository: repository));
  await tester.pumpAndSettle();
}

Future<void> _openClientsTab(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.people_alt_outlined));
  await tester.pumpAndSettle();
  expect(find.byType(ClientsScreen), findsOneWidget);
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Finder _clientCard(String groupKey) {
  return find.byKey(ClientsScreen.clientKey(groupKey));
}

Finder _withinClientCard(String groupKey, String text) {
  return find.descendant(of: _clientCard(groupKey), matching: find.text(text));
}

Finder _withinClientSummary(String text) {
  return find.descendant(
    of: find.byType(ClientSummaryCard),
    matching: find.text(text),
  );
}

void main() {
  group('Client directory', () {
    testWidgets(
      'lists clients grouped by phone or name with bookings and balances',
      (tester) async {
        await _pumpApp(tester, _repository());
        await _openClientsTab(tester);

        const ananyaKey = 'phone:9876543210';
        const nehaKey = 'name:neha & arjun kapoor';
        const priyaKey = 'name:priya mehta';
        const techNovaKey = 'phone:9999911111';

        expect(find.byType(ClientSummaryCard), findsNWidgets(4));
        expect(
          tester
              .widgetList<ClientSummaryCard>(find.byType(ClientSummaryCard))
              .map((card) => card.client.groupKey),
          [ananyaKey, nehaKey, priyaKey, techNovaKey],
        );

        // Two differently formatted phone numbers belong to the same client.
        expect(
          _withinClientCard(ananyaKey, 'Ananya & Rohit Sharma'),
          findsOneWidget,
        );
        expect(_withinClientCard(ananyaKey, '98765 43210'), findsOneWidget);
        expect(_withinClientCard(ananyaKey, '2 bookings'), findsOneWidget);
        expect(_withinClientCard(ananyaKey, 'Balance due'), findsOneWidget);
        expect(
          _withinClientCard(ananyaKey, formatMoney(215000)),
          findsOneWidget,
        );
        expect(find.text('Ananya Sharma'), findsNothing);

        // Bookings without a phone number group case-insensitively by name.
        expect(_withinClientCard(priyaKey, 'Priya Mehta'), findsOneWidget);
        expect(_withinClientCard(priyaKey, 'No phone number'), findsOneWidget);
        expect(_withinClientCard(priyaKey, '2 bookings'), findsOneWidget);
        expect(_withinClientCard(priyaKey, 'Balance due'), findsOneWidget);
        expect(_withinClientCard(priyaKey, formatMoney(55000)), findsOneWidget);
        expect(find.text('priya mehta'), findsNothing);

        expect(
          _withinClientCard(nehaKey, 'Neha & Arjun Kapoor'),
          findsOneWidget,
        );
        expect(_withinClientCard(nehaKey, 'No phone number'), findsOneWidget);
        expect(_withinClientCard(nehaKey, '1 booking'), findsOneWidget);
        expect(_withinClientCard(nehaKey, 'Paid in full'), findsOneWidget);
        expect(_withinClientCard(nehaKey, formatMoney(0)), findsOneWidget);

        expect(
          _withinClientCard(techNovaKey, 'TechNova Solutions'),
          findsOneWidget,
        );
        expect(_withinClientCard(techNovaKey, '99999 11111'), findsOneWidget);
        expect(_withinClientCard(techNovaKey, '1 booking'), findsOneWidget);
        expect(_withinClientCard(techNovaKey, 'Balance due'), findsOneWidget);
        expect(
          _withinClientCard(techNovaKey, formatMoney(250000)),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'opens a client\'s bookings and then the existing booking details screen',
      (tester) async {
        await _pumpApp(tester, _repository());
        await _openClientsTab(tester);

        await _tapVisible(tester, _clientCard('phone:9876543210'));

        expect(find.byType(ClientBookingsScreen), findsOneWidget);
        expect(find.byType(ClientSummaryCard), findsOneWidget);
        expect(_withinClientSummary('Ananya & Rohit Sharma'), findsOneWidget);
        expect(_withinClientSummary('98765 43210'), findsOneWidget);
        expect(_withinClientSummary('2 bookings'), findsOneWidget);
        expect(_withinClientSummary(formatMoney(215000)), findsOneWidget);
        expect(
          tester
              .widgetList<BookingCard>(find.byType(BookingCard))
              .map((card) => card.booking.id),
          ['BK-3001', 'BK-3002'],
        );

        await _tapVisible(
          tester,
          find.byKey(ClientBookingsScreen.bookingKey('BK-3002')),
        );

        expect(find.byType(BookingDetailsScreen), findsOneWidget);
        expect(find.text('BK-3002'), findsOneWidget);
        expect(find.text('Ananya Sharma'), findsOneWidget);
        expect(find.text('Sharma Sangeet Night'), findsOneWidget);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(ClientBookingsScreen), findsOneWidget);
        expect(find.byType(BookingDetailsScreen), findsNothing);

        await tester.pageBack();
        await tester.pumpAndSettle();
        expect(find.byType(ClientsScreen), findsOneWidget);
      },
    );

    testWidgets('refreshes client totals after deleting a booking', (
      tester,
    ) async {
      await _pumpApp(tester, _repository());
      await _openClientsTab(tester);

      await _tapVisible(tester, _clientCard('phone:9876543210'));
      await _tapVisible(
        tester,
        find.byKey(ClientBookingsScreen.bookingKey('BK-3002')),
      );
      expect(find.byType(BookingDetailsScreen), findsOneWidget);

      await _tapVisible(
        tester,
        find.byKey(BookingDetailsScreen.deleteButtonKey),
      );
      expect(find.text('Delete booking?'), findsOneWidget);
      await _tapVisible(tester, find.text('Delete'));

      expect(find.byType(BookingDetailsScreen), findsNothing);
      expect(find.byType(ClientBookingsScreen), findsOneWidget);
      expect(
        find.byKey(ClientBookingsScreen.bookingKey('BK-3002')),
        findsNothing,
      );
      expect(
        find.byKey(ClientBookingsScreen.bookingKey('BK-3001')),
        findsOneWidget,
      );
      expect(_withinClientSummary('1 booking'), findsOneWidget);
      expect(_withinClientSummary(formatMoney(175000)), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();

      expect(find.byType(ClientsScreen), findsOneWidget);
      expect(
        _withinClientCard('phone:9876543210', '1 booking'),
        findsOneWidget,
      );
      expect(
        _withinClientCard('phone:9876543210', formatMoney(175000)),
        findsOneWidget,
      );
      expect(_withinClientCard('phone:9876543210', '2 bookings'), findsNothing);
    });

    testWidgets(
      'shows an empty state when the last booking for a client is deleted',
      (tester) async {
        await _pumpApp(tester, _repository());
        await _openClientsTab(tester);

        await _tapVisible(tester, _clientCard('phone:9999911111'));
        await _tapVisible(
          tester,
          find.byKey(ClientBookingsScreen.bookingKey('BK-3003')),
        );

        await _tapVisible(
          tester,
          find.byKey(BookingDetailsScreen.deleteButtonKey),
        );
        await _tapVisible(tester, find.text('Delete'));

        expect(find.byType(ClientBookingsScreen), findsOneWidget);
        expect(find.text('Client not found'), findsOneWidget);
        expect(find.text('Back to clients'), findsOneWidget);

        await _tapVisible(
          tester,
          find.widgetWithText(FilledButton, 'Back to clients'),
        );

        expect(find.byType(ClientsScreen), findsOneWidget);
        expect(_clientCard('phone:9999911111'), findsNothing);
        expect(find.byType(ClientSummaryCard), findsNWidgets(3));
      },
    );

    testWidgets('shows an empty state when there are no bookings', (
      tester,
    ) async {
      await _pumpApp(tester, InMemoryBookingRepository());
      await _openClientsTab(tester);

      expect(find.text('No clients yet'), findsOneWidget);
      expect(
        find.textContaining(
          'Add a booking with a client name and phone number',
        ),
        findsOneWidget,
      );
      expect(find.byType(ClientSummaryCard), findsNothing);
    });

    testWidgets('shows a load error and recovers when retried', (tester) async {
      await _pumpApp(tester, _FlakyClientsRepository(_bookings()));
      await _openClientsTab(tester);

      expect(find.text("Couldn't load your clients"), findsOneWidget);
      expect(find.byType(ClientSummaryCard), findsNothing);

      await _tapVisible(tester, find.text('Try again'));

      expect(find.text("Couldn't load your clients"), findsNothing);
      expect(find.byType(ClientSummaryCard), findsNWidgets(4));
    });

    testWidgets('fits a narrow phone without overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpApp(tester, _repository());
      expect(tester.takeException(), isNull);

      await _openClientsTab(tester);
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(_clientCard('phone:9876543210'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await _tapVisible(tester, _clientCard('phone:9876543210'));
      expect(tester.takeException(), isNull);

      await tester.ensureVisible(
        find.byKey(ClientBookingsScreen.bookingKey('BK-3001')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await _tapVisible(
        tester,
        find.byKey(ClientBookingsScreen.bookingKey('BK-3001')),
      );
      expect(tester.takeException(), isNull);
      expect(find.byType(BookingDetailsScreen), findsOneWidget);
    });
  });
}
