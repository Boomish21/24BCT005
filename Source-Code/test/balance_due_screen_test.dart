import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/core/formatters/formatters.dart';
import 'package:notifyloop/features/balance_due/domain/balance_due_tracker.dart';
import 'package:notifyloop/features/balance_due/presentation/balance_due_screen.dart';
import 'package:notifyloop/features/bookings/presentation/booking_details_screen.dart';
import 'package:notifyloop/features/bookings/presentation/record_payment_screen.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/data/local_booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';
import 'package:shared_preferences/shared_preferences.dart';

DateTime _dayOffset(int days) {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day + days);
}

Booking _booking({
  required String id,
  required String eventTitle,
  required String customerName,
  required DateTime balanceDueDate,
  int totalAmount = 100000,
  int advanceAmount = 40000,
}) {
  return Booking(
    id: id,
    eventTitle: eventTitle,
    customerName: customerName,
    phoneNumber: '9876543210',
    eventDate: _dayOffset(30),
    totalAmount: totalAmount,
    advanceAmount: advanceAmount,
    balanceDueDate: balanceDueDate,
  );
}

Future<void> _pumpApp(WidgetTester tester, BookingRepository repository) async {
  await tester.pumpWidget(NotifyloopApp(repository: repository));
  await tester.pumpAndSettle();
}

Future<void> _openDueTracker(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.notifications_active_outlined));
  await tester.pumpAndSettle();
  expect(find.byType(BalanceDueScreen), findsOneWidget);
}

Future<void> _tapBookingRow(WidgetTester tester, String bookingId) async {
  final row = find.byKey(BalanceDueScreen.bookingKey(bookingId));
  await tester.ensureVisible(row);
  await tester.pumpAndSettle();
  await tester.tap(row);
  await tester.pumpAndSettle();
}

class _FlakyDueRepository implements BookingRepository {
  _FlakyDueRepository(this._stored);

  List<Booking> _stored;
  int fetchCount = 0;
  bool failNextFetch = false;

  @override
  Future<List<Booking>> fetchBookings() async {
    fetchCount++;
    if (failNextFetch) {
      failNextFetch = false;
      throw StateError('Temporary failure');
    }
    return List.unmodifiable(_stored);
  }

  @override
  Future<void> replaceAll(List<Booking> bookings) async {
    _stored = List.of(bookings);
  }
}

void main() {
  group('Balance due tracker screen', () {
    testWidgets(
      'groups outstanding balances and shows client, event, amount and due date',
      (tester) async {
        final overdueEarlyDue = _dayOffset(-5);
        final overdueLateDue = _dayOffset(-2);
        final dueToday = _dayOffset(0);
        final dueSoonTwo = _dayOffset(2);
        final dueSoonSeven = _dayOffset(7);
        final laterDue = _dayOffset(8);

        final repository = InMemoryBookingRepository(
          initialBookings: [
            _booking(
              id: 'BK-1001',
              eventTitle: 'Kapoor Engagement Ceremony',
              customerName: 'Neha & Arjun Kapoor',
              balanceDueDate: overdueEarlyDue,
              totalAmount: 150000,
              advanceAmount: 50000,
            ),
            _booking(
              id: 'BK-1002',
              eventTitle: 'Verma Reception',
              customerName: 'Rohit Verma',
              balanceDueDate: overdueLateDue,
              totalAmount: 90000,
              advanceAmount: 40000,
            ),
            _booking(
              id: 'BK-1003',
              eventTitle: 'Sharma Wedding Reception',
              customerName: 'Ananya & Rohit Sharma',
              balanceDueDate: dueToday,
              totalAmount: 250000,
              advanceAmount: 100000,
            ),
            _booking(
              id: 'BK-1004',
              eventTitle: 'Iyer Sangeet Night',
              customerName: 'Kavya & Dev Iyer',
              balanceDueDate: dueSoonTwo,
              totalAmount: 180000,
              advanceAmount: 60000,
            ),
            _booking(
              id: 'BK-1005',
              eventTitle: 'TechNova Annual Summit',
              customerName: 'TechNova Solutions',
              balanceDueDate: dueSoonSeven,
              totalAmount: 400000,
              advanceAmount: 150000,
            ),
            _booking(
              id: 'BK-1006',
              eventTitle: 'Mehta Birthday Celebration',
              customerName: 'Priya Mehta',
              balanceDueDate: laterDue,
              totalAmount: 85000,
              advanceAmount: 30000,
            ),
            _booking(
              id: 'BK-1007',
              eventTitle: 'Settled Past Event',
              customerName: 'Settled Client',
              balanceDueDate: overdueEarlyDue,
              totalAmount: 60000,
              advanceAmount: 60000,
            ),
          ],
        );

        await _pumpApp(tester, repository);
        await _openDueTracker(tester);

        expect(find.text('Balance due tracker'), findsOneWidget);
        final overdueGroup = find.byKey(
          BalanceDueScreen.groupKey(BalanceDueBucket.overdue),
        );
        final dueTodayGroup = find.byKey(
          BalanceDueScreen.groupKey(BalanceDueBucket.dueToday),
        );
        final dueSoonGroup = find.byKey(
          BalanceDueScreen.groupKey(BalanceDueBucket.dueSoon),
        );
        expect(overdueGroup, findsOneWidget);
        expect(dueTodayGroup, findsOneWidget);
        expect(dueSoonGroup, findsOneWidget);

        // Groups appear in urgency order.
        expect(
          tester.getTopLeft(overdueGroup).dy,
          lessThan(tester.getTopLeft(dueTodayGroup).dy),
        );
        expect(
          tester.getTopLeft(dueTodayGroup).dy,
          lessThan(tester.getTopLeft(dueSoonGroup).dy),
        );

        // Every tracked row shows the event, client, outstanding amount and
        // balance due date in its matching group.
        void expectRow({
          required BalanceDueBucket bucket,
          required String id,
          required String eventTitle,
          required String clientName,
          required int outstanding,
          required DateTime dueDate,
        }) {
          final group = find.byKey(BalanceDueScreen.groupKey(bucket));
          final row = find.byKey(BalanceDueScreen.bookingKey(id));
          expect(find.descendant(of: group, matching: row), findsOneWidget);
          expect(
            find.descendant(of: row, matching: find.text(eventTitle)),
            findsOneWidget,
          );
          expect(
            find.descendant(of: row, matching: find.text(clientName)),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: row,
              matching: find.text(formatMoney(outstanding)),
            ),
            findsOneWidget,
          );
          expect(
            find.descendant(
              of: row,
              matching: find.text('Due ${formatEventDate(dueDate)}'),
            ),
            findsOneWidget,
          );
        }

        expectRow(
          bucket: BalanceDueBucket.overdue,
          id: 'BK-1001',
          eventTitle: 'Kapoor Engagement Ceremony',
          clientName: 'Neha & Arjun Kapoor',
          outstanding: 100000,
          dueDate: overdueEarlyDue,
        );
        expectRow(
          bucket: BalanceDueBucket.overdue,
          id: 'BK-1002',
          eventTitle: 'Verma Reception',
          clientName: 'Rohit Verma',
          outstanding: 50000,
          dueDate: overdueLateDue,
        );
        expectRow(
          bucket: BalanceDueBucket.dueToday,
          id: 'BK-1003',
          eventTitle: 'Sharma Wedding Reception',
          clientName: 'Ananya & Rohit Sharma',
          outstanding: 150000,
          dueDate: dueToday,
        );
        expectRow(
          bucket: BalanceDueBucket.dueSoon,
          id: 'BK-1004',
          eventTitle: 'Iyer Sangeet Night',
          clientName: 'Kavya & Dev Iyer',
          outstanding: 120000,
          dueDate: dueSoonTwo,
        );
        expectRow(
          bucket: BalanceDueBucket.dueSoon,
          id: 'BK-1005',
          eventTitle: 'TechNova Annual Summit',
          clientName: 'TechNova Solutions',
          outstanding: 250000,
          dueDate: dueSoonSeven,
        );

        // Relative status tags make the urgency clear.
        expect(find.text('Overdue by 5 days'), findsOneWidget);
        expect(find.text('Overdue by 2 days'), findsOneWidget);
        expect(find.text('Due today'), findsOneWidget);
        expect(find.text('Due in 2 days'), findsOneWidget);
        expect(find.text('Due in 7 days'), findsOneWidget);

        // The overview and section headers total the tracked balances.
        expect(find.text('Tracked outstanding'), findsOneWidget);
        expect(find.text(formatMoney(670000)), findsOneWidget);
        expect(find.text('2 overdue'), findsOneWidget);
        expect(find.text('1 due today'), findsOneWidget);
        expect(find.text('2 due soon'), findsOneWidget);
        expect(
          find.descendant(
            of: overdueGroup,
            matching: find.text(formatMoney(150000)),
          ),
          findsOneWidget,
        );
        expect(
          find.descendant(
            of: dueSoonGroup,
            matching: find.text(formatMoney(370000)),
          ),
          findsOneWidget,
        );

        // Paid bookings and balances outside the 7-day window are excluded.
        expect(find.text('Mehta Birthday Celebration'), findsNothing);
        expect(find.text('Priya Mehta'), findsNothing);
        expect(find.text('Settled Past Event'), findsNothing);
        expect(find.text('Settled Client'), findsNothing);
      },
    );

    testWidgets('opens details, records full payment and refreshes the tracker from local '
        'storage', (tester) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final repository = LocalBookingRepository(preferences: preferences);
      await repository.replaceAll([
        _booking(
          id: 'BK-2001',
          eventTitle: 'Sharma Wedding Reception',
          customerName: 'Ananya & Rohit Sharma',
          balanceDueDate: _dayOffset(0),
          totalAmount: 100000,
          advanceAmount: 40000,
        ),
      ]);

      await _pumpApp(tester, repository);
      await _openDueTracker(tester);

      final row = find.byKey(BalanceDueScreen.bookingKey('BK-2001'));
      expect(row, findsOneWidget);
      expect(find.text('Sharma Wedding Reception'), findsOneWidget);
      expect(
        find.descendant(of: row, matching: find.text(formatMoney(60000))),
        findsOneWidget,
      );

      // Tapping the row opens the existing booking details screen.
      await _tapBookingRow(tester, 'BK-2001');
      expect(find.byType(BookingDetailsScreen), findsOneWidget);
      expect(find.text('Booking details'), findsOneWidget);
      expect(find.text('Sharma Wedding Reception'), findsOneWidget);
      expect(find.text('Ananya & Rohit Sharma'), findsOneWidget);

      // Settle the outstanding balance through the existing payment flow.
      final recordButton = find.text('Record payment');
      await tester.ensureVisible(recordButton);
      await tester.pumpAndSettle();
      await tester.tap(recordButton);
      await tester.pumpAndSettle();
      expect(find.byType(RecordPaymentScreen), findsOneWidget);

      final amountField = find.byKey(RecordPaymentScreen.amountFieldKey);
      await tester.ensureVisible(amountField);
      await tester.pumpAndSettle();
      await tester.enterText(amountField, '60000');
      await tester.pump();

      final saveButton = find.byKey(RecordPaymentScreen.saveButtonKey);
      await tester.ensureVisible(saveButton);
      await tester.pumpAndSettle();
      await tester.tap(saveButton);
      await tester.pumpAndSettle();

      expect(find.byType(RecordPaymentScreen), findsNothing);
      expect(find.byType(BookingDetailsScreen), findsOneWidget);
      expect(find.text('Paid in full'), findsOneWidget);
      expect(find.text('Record payment'), findsNothing);

      // Returning to the tracker reloads it; the paid booking is gone.
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(BalanceDueScreen), findsOneWidget);
      expect(find.text('No balances to track'), findsOneWidget);
      expect(find.byKey(BalanceDueScreen.bookingKey('BK-2001')), findsNothing);
      expect(
        find.byKey(BalanceDueScreen.groupKey(BalanceDueBucket.dueToday)),
        findsNothing,
      );
      expect(find.text('Sharma Wedding Reception'), findsNothing);

      // The payment was saved through the local repository.
      final reopened = LocalBookingRepository(preferences: preferences);
      final stored = (await reopened.fetchBookings()).single;
      expect(stored.id, 'BK-2001');
      expect(stored.totalAmount, 100000);
      expect(stored.advanceAmount, 100000);
      expect(stored.outstandingAmount, 0);
      expect(stored.payments, hasLength(1));
      expect(stored.payments.single.amount, 60000);
    });

    testWidgets('shows an empty state when nothing is due soon or overdue', (
      tester,
    ) async {
      final repository = InMemoryBookingRepository(
        initialBookings: [
          _booking(
            id: 'BK-2101',
            eventTitle: 'Settled Past Event',
            customerName: 'Settled Client',
            balanceDueDate: _dayOffset(-3),
            totalAmount: 100000,
            advanceAmount: 100000,
          ),
          _booking(
            id: 'BK-2102',
            eventTitle: 'Later Event',
            customerName: 'Later Client',
            balanceDueDate: _dayOffset(8),
            totalAmount: 100000,
            advanceAmount: 20000,
          ),
        ],
      );

      await _pumpApp(tester, repository);
      await _openDueTracker(tester);

      expect(find.text('No balances to track'), findsOneWidget);
      expect(
        find.text(
          "You're all caught up. Bookings with overdue balances or a "
          'balance due in the next 7 days will appear here.',
        ),
        findsOneWidget,
      );
      expect(find.text('Overdue'), findsNothing);
      expect(find.text('Due Today'), findsNothing);
      expect(find.text('Due Soon'), findsNothing);
      expect(find.text('Settled Past Event'), findsNothing);
      expect(find.text('Later Event'), findsNothing);
    });

    testWidgets('shows an error state and recovers on retry', (tester) async {
      final repository = _FlakyDueRepository([
        _booking(
          id: 'BK-2201',
          eventTitle: 'Sharma Wedding Reception',
          customerName: 'Ananya & Rohit Sharma',
          balanceDueDate: _dayOffset(0),
        ),
      ]);

      await _pumpApp(tester, repository);
      repository.failNextFetch = true;
      await _openDueTracker(tester);

      expect(find.text("Couldn't load your due balances"), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.text('Sharma Wedding Reception'), findsNothing);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();

      expect(find.text("Couldn't load your due balances"), findsNothing);
      expect(find.text('Balance due tracker'), findsOneWidget);
      expect(find.text('Sharma Wedding Reception'), findsOneWidget);
      expect(repository.fetchCount, 3);
    });

    testWidgets('lays out without overflow on a narrow phone', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repository = InMemoryBookingRepository(
        initialBookings: [
          _booking(
            id: 'BK-3001',
            eventTitle:
                'Ananya and Rohit Sharma Wedding Reception and Sangeet Night',
            customerName: 'Ananya Sharma and Rohit Sharma Families',
            balanceDueDate: _dayOffset(-10),
            totalAmount: 12500000,
            advanceAmount: 2500000,
          ),
          _booking(
            id: 'BK-3002',
            eventTitle: 'TechNova Annual Leadership Summit and Awards Evening',
            customerName: 'TechNova Solutions Private Limited',
            balanceDueDate: _dayOffset(0),
            totalAmount: 12500000,
            advanceAmount: 2500000,
          ),
          _booking(
            id: 'BK-3003',
            eventTitle: 'Mehta Birthday Celebration and Family Dinner',
            customerName: 'Priya Mehta and Extended Family',
            balanceDueDate: _dayOffset(3),
            totalAmount: 12500000,
            advanceAmount: 2500000,
          ),
        ],
      );

      await _pumpApp(tester, repository);
      expect(tester.takeException(), isNull);
      await _openDueTracker(tester);
      expect(tester.takeException(), isNull);

      final lastRow = find.byKey(BalanceDueScreen.bookingKey('BK-3003'));
      await tester.ensureVisible(lastRow);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.byKey(BalanceDueScreen.groupKey(BalanceDueBucket.dueSoon)),
        findsOneWidget,
      );
    });
  });
}
