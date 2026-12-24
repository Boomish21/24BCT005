import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/core/theme/app_theme.dart';
import 'package:notifyloop/features/balance_due/presentation/balance_due_screen.dart';
import 'package:notifyloop/features/bookings/presentation/booking_form_screen.dart';
import 'package:notifyloop/features/calendar/presentation/calendar_screen.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';
import 'package:notifyloop/features/dashboard/presentation/dashboard_screen.dart';

Booking _booking() {
  final now = DateTime.now();
  return Booking(
    id: 'BK-3001',
    eventTitle: 'Sharma Wedding Reception',
    customerName: 'Ananya & Rohit Sharma',
    eventDate: DateTime(now.year + 1, 1, 12),
    balanceDueDate: DateTime(now.year + 1, 1, 5),
    totalAmount: 100000,
    advanceAmount: 40000,
    category: EventCategory.wedding,
  );
}

Future<void> _pumpApp(WidgetTester tester, BookingRepository repository) async {
  await tester.pumpWidget(NotifyloopApp(repository: repository));
  await tester.pumpAndSettle();
}

Future<void> _tapQuickAction(WidgetTester tester, Key key) async {
  final action = find.byKey(key);
  await tester.ensureVisible(action);
  await tester.pumpAndSettle();
  await tester.tap(action);
  await tester.pumpAndSettle();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('displays all three quick actions on the dashboard', (
    tester,
  ) async {
    final repository = InMemoryBookingRepository(initialBookings: [_booking()]);
    await _pumpApp(tester, repository);

    expect(find.text('Quick actions'), findsOneWidget);
    expect(find.text('New Booking'), findsOneWidget);
    expect(find.text('Event Calendar'), findsOneWidget);
    expect(find.text('Balance Due Tracker'), findsOneWidget);
  });

  testWidgets('New Booking shortcut opens the booking form', (tester) async {
    final repository = InMemoryBookingRepository(initialBookings: [_booking()]);
    await _pumpApp(tester, repository);

    await _tapQuickAction(tester, DashboardScreen.quickActionNewBookingKey);
    expect(find.byType(BookingFormScreen), findsOneWidget);
  });

  testWidgets('Event Calendar shortcut opens the Calendar tab', (tester) async {
    final repository = InMemoryBookingRepository(initialBookings: [_booking()]);
    await _pumpApp(tester, repository);

    await _tapQuickAction(tester, DashboardScreen.quickActionCalendarKey);
    expect(find.byType(CalendarScreen), findsOneWidget);

    final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navBar.selectedIndex, 3);
  });

  testWidgets('Balance Due Tracker shortcut opens the Due tracker tab', (
    tester,
  ) async {
    final repository = InMemoryBookingRepository(initialBookings: [_booking()]);
    await _pumpApp(tester, repository);

    await _tapQuickAction(tester, DashboardScreen.quickActionBalanceDueKey);
    expect(find.byType(BalanceDueScreen), findsOneWidget);

    final navBar = tester.widget<NavigationBar>(find.byType(NavigationBar));
    expect(navBar.selectedIndex, 4);
  });

  testWidgets('standalone DashboardScreen pushes Calendar and Due tracker', (
    tester,
  ) async {
    final repository = InMemoryBookingRepository(initialBookings: [_booking()]);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: DashboardScreen(repository: repository),
      ),
    );
    await tester.pumpAndSettle();

    await _tapQuickAction(tester, DashboardScreen.quickActionCalendarKey);
    expect(find.byType(CalendarScreen), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();

    await _tapQuickAction(tester, DashboardScreen.quickActionBalanceDueKey);
    expect(find.byType(BalanceDueScreen), findsOneWidget);
  });

  testWidgets('quick actions lay out without overflow on a narrow phone', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    final repository = InMemoryBookingRepository(initialBookings: [_booking()]);
    await _pumpApp(tester, repository);

    expect(find.text('Quick actions'), findsOneWidget);
    expect(find.text('New Booking'), findsOneWidget);
    expect(find.text('Event Calendar'), findsOneWidget);
    expect(find.text('Balance Due Tracker'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
