import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/core/formatters/formatters.dart';
import 'package:notifyloop/core/theme/app_theme.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';
import 'package:notifyloop/features/monthly_summary/domain/monthly_business_summary.dart';
import 'package:notifyloop/features/monthly_summary/presentation/monthly_summary_screen.dart';

Booking _booking({
  required String id,
  required DateTime eventDate,
  required int totalAmount,
  required EventCategory category,
}) {
  return Booking(
    id: id,
    eventTitle: 'Event $id',
    customerName: 'Client $id',
    eventDate: eventDate,
    totalAmount: totalAmount,
    advanceAmount: 0,
    category: category,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final janBookings = [
    _booking(
      id: 'BK-1',
      eventDate: DateTime(2026, 1, 5),
      totalAmount: 100000,
      category: EventCategory.wedding,
    ),
    _booking(
      id: 'BK-2',
      eventDate: DateTime(2026, 1, 15),
      totalAmount: 150000,
      category: EventCategory.wedding,
    ),
    _booking(
      id: 'BK-3',
      eventDate: DateTime(2026, 1, 20),
      totalAmount: 40000,
      category: EventCategory.birthday,
    ),
  ];

  final febBookings = [
    _booking(
      id: 'BK-4',
      eventDate: DateTime(2026, 2, 10),
      totalAmount: 200000,
      category: EventCategory.corporate,
    ),
    _booking(
      id: 'BK-5',
      eventDate: DateTime(2026, 2, 18),
      totalAmount: 75000,
      category: EventCategory.festival,
    ),
  ];

  test('MonthlyBusinessSummary computes counts and values for all 5 categories', () {
    final summary = MonthlyBusinessSummary.fromBookings(
      [...janBookings, ...febBookings],
      month: DateTime(2026, 1),
    );

    expect(summary.categorySummaries.map((c) => c.category).toList(), [
      EventCategory.wedding,
      EventCategory.birthday,
      EventCategory.corporate,
      EventCategory.festival,
      EventCategory.other,
    ]);

    final byCategory = {
      for (final item in summary.categorySummaries) item.category: item,
    };
    expect(byCategory[EventCategory.wedding]!.bookingCount, 2);
    expect(byCategory[EventCategory.wedding]!.totalBookingValue, 250000);
    expect(byCategory[EventCategory.birthday]!.bookingCount, 1);
    expect(byCategory[EventCategory.birthday]!.totalBookingValue, 40000);
    expect(byCategory[EventCategory.corporate]!.bookingCount, 0);
    expect(byCategory[EventCategory.corporate]!.totalBookingValue, 0);
    expect(byCategory[EventCategory.festival]!.bookingCount, 0);
    expect(byCategory[EventCategory.other]!.bookingCount, 0);
  });

  testWidgets('MonthlySummaryScreen updates category summary on month change', (
    tester,
  ) async {
    final repository = InMemoryBookingRepository(
      initialBookings: [...janBookings, ...febBookings],
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: MonthlySummaryScreen(
          repository: repository,
          initialMonth: DateTime(2026, 1),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Event category summary'), findsOneWidget);
    final weddingRow = find.byKey(
      MonthlySummaryScreen.categoryRowKey(EventCategory.wedding),
    );
    expect(
      find.descendant(of: weddingRow, matching: find.text('2 bookings')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: weddingRow,
        matching: find.text(formatMoney(250000)),
      ),
      findsOneWidget,
    );
    final birthdayRow = find.byKey(
      MonthlySummaryScreen.categoryRowKey(EventCategory.birthday),
    );
    expect(
      find.descendant(of: birthdayRow, matching: find.text('1 booking')),
      findsOneWidget,
    );

    // Move to February.
    await tester.tap(find.byKey(MonthlySummaryScreen.nextMonthButtonKey));
    await tester.pumpAndSettle();

    final corporateRow = find.byKey(
      MonthlySummaryScreen.categoryRowKey(EventCategory.corporate),
    );
    expect(
      find.descendant(of: corporateRow, matching: find.text('1 booking')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: corporateRow,
        matching: find.text(formatMoney(200000)),
      ),
      findsOneWidget,
    );
    final festivalRow = find.byKey(
      MonthlySummaryScreen.categoryRowKey(EventCategory.festival),
    );
    expect(
      find.descendant(of: festivalRow, matching: find.text('1 booking')),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: festivalRow,
        matching: find.text(formatMoney(75000)),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(of: weddingRow, matching: find.text('0 bookings')),
      findsOneWidget,
    );
  });
}
