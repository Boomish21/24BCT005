import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/core/formatters/formatters.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/data/local_booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';
import 'package:notifyloop/features/dashboard/presentation/dashboard_screen.dart';
import 'package:notifyloop/features/monthly_summary/presentation/monthly_summary_screen.dart';
import 'package:notifyloop/features/monthly_summary/presentation/widgets/monthly_summary_grid.dart';
import 'package:shared_preferences/shared_preferences.dart';

DateTime _monthDate(int monthOffset, int day) {
  final now = DateTime.now();
  return DateTime(now.year, now.month + monthOffset, day);
}

DateTime _monthStart(int monthOffset) {
  final now = DateTime.now();
  return DateTime(now.year, now.month + monthOffset);
}

Booking _booking({
  required String id,
  required DateTime eventDate,
  required int totalAmount,
  required int advanceAmount,
}) {
  return Booking(
    id: id,
    eventTitle: 'Event $id',
    customerName: 'Client $id',
    eventDate: eventDate,
    totalAmount: totalAmount,
    advanceAmount: advanceAmount,
  );
}

class _FlakySummaryRepository implements BookingRepository {
  _FlakySummaryRepository(this._stored);

  List<Booking> _stored;
  int fetchCount = 0;
  int? failOnCall;

  @override
  Future<List<Booking>> fetchBookings() async {
    fetchCount++;
    if (fetchCount == failOnCall) {
      throw StateError('Temporary failure');
    }
    return List.unmodifiable(_stored);
  }

  @override
  Future<void> replaceAll(List<Booking> bookings) async {
    _stored = List.of(bookings);
  }
}

Future<void> _pumpApp(WidgetTester tester, BookingRepository repository) async {
  await tester.pumpWidget(NotifyloopApp(repository: repository));
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _openMonthlySummary(WidgetTester tester) async {
  await _tapVisible(
    tester,
    find.byKey(DashboardScreen.monthlySummaryButtonKey),
  );
  expect(find.byType(MonthlySummaryScreen), findsOneWidget);
}

Finder _withinMetric(Key key, String text) {
  return find.descendant(of: find.byKey(key), matching: find.text(text));
}

String _monthLabel(WidgetTester tester) {
  return tester
      .widget<Text>(find.byKey(MonthlySummaryScreen.monthLabelKey))
      .data!;
}

void _expectSummary(
  WidgetTester tester, {
  required int bookings,
  required int bookingValue,
  required int amountPaid,
  required int outstanding,
}) {
  expect(find.byKey(MonthlySummaryScreen.emptyStateKey), findsNothing);
  expect(find.byKey(MonthlySummaryGrid.totalBookingsKey), findsOneWidget);
  expect(find.byKey(MonthlySummaryGrid.totalBookingValueKey), findsOneWidget);
  expect(find.byKey(MonthlySummaryGrid.totalAmountPaidKey), findsOneWidget);
  expect(
    find.byKey(MonthlySummaryGrid.totalOutstandingBalanceKey),
    findsOneWidget,
  );
  expect(
    _withinMetric(MonthlySummaryGrid.totalBookingsKey, '$bookings'),
    findsOneWidget,
  );
  expect(
    _withinMetric(
      MonthlySummaryGrid.totalBookingValueKey,
      formatMoney(bookingValue),
    ),
    findsOneWidget,
  );
  expect(
    _withinMetric(
      MonthlySummaryGrid.totalAmountPaidKey,
      formatMoney(amountPaid),
    ),
    findsOneWidget,
  );
  expect(
    _withinMetric(
      MonthlySummaryGrid.totalOutstandingBalanceKey,
      formatMoney(outstanding),
    ),
    findsOneWidget,
  );
}

void _expectEmptyMonth(WidgetTester tester, DateTime month) {
  expect(find.byKey(MonthlySummaryScreen.emptyStateKey), findsOneWidget);
  expect(find.text('No bookings in ${formatMonthYear(month)}'), findsOneWidget);
  expect(find.byKey(MonthlySummaryGrid.totalBookingsKey), findsNothing);
  expect(find.byKey(MonthlySummaryGrid.totalBookingValueKey), findsNothing);
  expect(find.byKey(MonthlySummaryGrid.totalAmountPaidKey), findsNothing);
  expect(
    find.byKey(MonthlySummaryGrid.totalOutstandingBalanceKey),
    findsNothing,
  );
}

void main() {
  group('Monthly business summary', () {
    testWidgets(
      'opens from the Dashboard and totals only the selected event month',
      (tester) async {
        final currentMonth = _monthStart(0);
        final repository = InMemoryBookingRepository(
          initialBookings: [
            _booking(
              id: 'previous-month',
              eventDate: _monthDate(-1, 10),
              totalAmount: 300000,
              advanceAmount: 100000,
            ),
            _booking(
              id: 'current-one',
              eventDate: _monthDate(0, 5),
              totalAmount: 250000,
              advanceAmount: 75000,
            ),
            _booking(
              id: 'current-two',
              eventDate: _monthDate(0, 15),
              totalAmount: 100000,
              advanceAmount: 100000,
            ),
            _booking(
              id: 'current-three',
              eventDate: _monthDate(0, 25),
              totalAmount: 50000,
              advanceAmount: 20000,
            ),
            _booking(
              id: 'next-month',
              eventDate: _monthDate(1, 12),
              totalAmount: 500000,
              advanceAmount: 450000,
            ),
          ],
        );

        await _pumpApp(tester, repository);

        final summaryButton = find.byKey(
          DashboardScreen.monthlySummaryButtonKey,
        );
        await tester.ensureVisible(summaryButton);
        await tester.pumpAndSettle();
        expect(find.text('Monthly summary'), findsOneWidget);
        await _openMonthlySummary(tester);

        expect(find.text('Monthly summary'), findsOneWidget);
        expect(
          find.text('Bookings and payments grouped by their event date month.'),
          findsOneWidget,
        );
        expect(_monthLabel(tester), formatMonthYear(currentMonth));
        expect(
          find.byKey(MonthlySummaryScreen.previousMonthButtonKey),
          findsOneWidget,
        );
        expect(
          find.byKey(MonthlySummaryScreen.nextMonthButtonKey),
          findsOneWidget,
        );

        _expectSummary(
          tester,
          bookings: 3,
          bookingValue: 400000,
          amountPaid: 195000,
          outstanding: 205000,
        );

        expect(
          _withinMetric(MonthlySummaryGrid.totalBookingsKey, 'Total bookings'),
          findsOneWidget,
        );
        expect(
          _withinMetric(
            MonthlySummaryGrid.totalBookingValueKey,
            'Total booking value',
          ),
          findsOneWidget,
        );
        expect(
          _withinMetric(
            MonthlySummaryGrid.totalAmountPaidKey,
            'Total amount paid',
          ),
          findsOneWidget,
        );
        expect(
          _withinMetric(
            MonthlySummaryGrid.totalOutstandingBalanceKey,
            'Total outstanding balance',
          ),
          findsOneWidget,
        );
        expect(
          _withinMetric(
            MonthlySummaryGrid.totalBookingsKey,
            '3 events in ${formatMonthYear(currentMonth)}',
          ),
          findsOneWidget,
        );
        expect(
          _withinMetric(
            MonthlySummaryGrid.totalOutstandingBalanceKey,
            'Still to be collected',
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'moves between previous and next months and shows empty months',
      (tester) async {
        final previousMonth = _monthStart(-1);
        final twoMonthsAgo = _monthStart(-2);
        final currentMonth = _monthStart(0);
        final nextMonth = _monthStart(1);
        final repository = InMemoryBookingRepository(
          initialBookings: [
            _booking(
              id: 'previous',
              eventDate: _monthDate(-1, 10),
              totalAmount: 150000,
              advanceAmount: 150000,
            ),
            _booking(
              id: 'current',
              eventDate: _monthDate(0, 14),
              totalAmount: 250000,
              advanceAmount: 75000,
            ),
            _booking(
              id: 'next',
              eventDate: _monthDate(1, 18),
              totalAmount: 120000,
              advanceAmount: 40000,
            ),
          ],
        );

        await _pumpApp(tester, repository);
        await _openMonthlySummary(tester);

        expect(_monthLabel(tester), formatMonthYear(currentMonth));
        _expectSummary(
          tester,
          bookings: 1,
          bookingValue: 250000,
          amountPaid: 75000,
          outstanding: 175000,
        );

        final previousButton = find.byKey(
          MonthlySummaryScreen.previousMonthButtonKey,
        );
        final nextButton = find.byKey(MonthlySummaryScreen.nextMonthButtonKey);

        await _tapVisible(tester, previousButton);
        expect(_monthLabel(tester), formatMonthYear(previousMonth));
        _expectSummary(
          tester,
          bookings: 1,
          bookingValue: 150000,
          amountPaid: 150000,
          outstanding: 0,
        );
        expect(
          _withinMetric(
            MonthlySummaryGrid.totalOutstandingBalanceKey,
            'All payments settled',
          ),
          findsOneWidget,
        );

        await _tapVisible(tester, previousButton);
        expect(_monthLabel(tester), formatMonthYear(twoMonthsAgo));
        _expectEmptyMonth(tester, twoMonthsAgo);

        await _tapVisible(tester, nextButton);
        expect(_monthLabel(tester), formatMonthYear(previousMonth));
        _expectSummary(
          tester,
          bookings: 1,
          bookingValue: 150000,
          amountPaid: 150000,
          outstanding: 0,
        );

        await _tapVisible(tester, nextButton);
        expect(_monthLabel(tester), formatMonthYear(currentMonth));
        _expectSummary(
          tester,
          bookings: 1,
          bookingValue: 250000,
          amountPaid: 75000,
          outstanding: 175000,
        );

        await _tapVisible(tester, nextButton);
        expect(_monthLabel(tester), formatMonthYear(nextMonth));
        _expectSummary(
          tester,
          bookings: 1,
          bookingValue: 120000,
          amountPaid: 40000,
          outstanding: 80000,
        );
      },
    );

    testWidgets(
      'opens from the empty Dashboard and shows an empty current month',
      (tester) async {
        final currentMonth = _monthStart(0);

        await _pumpApp(tester, InMemoryBookingRepository());

        expect(find.text('No bookings yet'), findsOneWidget);
        expect(find.text('Load sample data'), findsOneWidget);
        expect(find.text('Monthly summary'), findsOneWidget);

        await _openMonthlySummary(tester);

        expect(_monthLabel(tester), formatMonthYear(currentMonth));
        _expectEmptyMonth(tester, currentMonth);
        expect(
          find.byKey(MonthlySummaryScreen.previousMonthButtonKey),
          findsOneWidget,
        );
        expect(
          find.byKey(MonthlySummaryScreen.nextMonthButtonKey),
          findsOneWidget,
        );

        await _tapVisible(
          tester,
          find.byKey(MonthlySummaryScreen.previousMonthButtonKey),
        );
        final previousMonth = _monthStart(-1);
        expect(_monthLabel(tester), formatMonthYear(previousMonth));
        _expectEmptyMonth(tester, previousMonth);
      },
    );

    testWidgets('shows a load error and recovers on retry', (tester) async {
      final repository = _FlakySummaryRepository([
        _booking(
          id: 'current',
          eventDate: _monthDate(0, 10),
          totalAmount: 200000,
          advanceAmount: 80000,
        ),
      ]);

      await _pumpApp(tester, repository);
      repository.failOnCall = 2;

      await _openMonthlySummary(tester);

      expect(find.text("Couldn't load your monthly summary"), findsOneWidget);
      expect(find.text('Try again'), findsOneWidget);
      expect(find.byKey(MonthlySummaryGrid.totalBookingsKey), findsNothing);

      await _tapVisible(tester, find.text('Try again'));

      expect(find.text("Couldn't load your monthly summary"), findsNothing);
      _expectSummary(
        tester,
        bookings: 1,
        bookingValue: 200000,
        amountPaid: 80000,
        outstanding: 120000,
      );
      expect(repository.fetchCount, 3);
    });

    testWidgets('reads totals from the local booking repository', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final preferences = await SharedPreferences.getInstance();
      final repository = LocalBookingRepository(
        preferences: preferences,
        seedBookings: () => const [],
      );
      await repository.replaceAll([
        _booking(
          id: 'stored-current',
          eventDate: _monthDate(0, 8),
          totalAmount: 180000,
          advanceAmount: 60000,
        ),
        _booking(
          id: 'stored-current-two',
          eventDate: _monthDate(0, 22),
          totalAmount: 90000,
          advanceAmount: 90000,
        ),
        _booking(
          id: 'stored-previous',
          eventDate: _monthDate(-1, 9),
          totalAmount: 500000,
          advanceAmount: 100000,
        ),
      ]);

      await _pumpApp(tester, repository);
      await _openMonthlySummary(tester);

      _expectSummary(
        tester,
        bookings: 2,
        bookingValue: 270000,
        amountPaid: 150000,
        outstanding: 120000,
      );
    });

    testWidgets('fits a narrow phone without overflow', (tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repository = InMemoryBookingRepository(
        initialBookings: [
          _booking(
            id: 'large',
            eventDate: _monthDate(0, 10),
            totalAmount: 1250000,
            advanceAmount: 500000,
          ),
        ],
      );

      await _pumpApp(tester, repository);
      expect(tester.takeException(), isNull);

      await _openMonthlySummary(tester);
      expect(tester.takeException(), isNull);
      expect(_monthLabel(tester), formatMonthYear(_monthStart(0)));

      await tester.ensureVisible(
        find.byKey(MonthlySummaryGrid.totalOutstandingBalanceKey),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      _expectSummary(
        tester,
        bookings: 1,
        bookingValue: 1250000,
        amountPaid: 500000,
        outstanding: 750000,
      );

      await tester.ensureVisible(
        find.byKey(MonthlySummaryScreen.nextMonthButtonKey),
      );
      await tester.pumpAndSettle();
      await _tapVisible(
        tester,
        find.byKey(MonthlySummaryScreen.nextMonthButtonKey),
      );
      expect(tester.takeException(), isNull);
      _expectEmptyMonth(tester, _monthStart(1));
    });
  });
}
