import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/core/theme/app_theme.dart';
import 'package:notifyloop/features/bookings/data/phone_dialer_service.dart';
import 'package:notifyloop/features/bookings/presentation/booking_details_screen.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/domain/booking.dart';

Booking _booking({String phoneNumber = '+91 98765 43210'}) {
  final now = DateTime.now();
  return Booking(
    id: 'BK-1042',
    eventTitle: 'Sharma Wedding Reception',
    customerName: 'Ananya & Rohit Sharma',
    phoneNumber: phoneNumber,
    eventDate: DateTime(now.year + 1, 1, 12),
    totalAmount: 250000,
    advanceAmount: 75000,
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('buildDialUri builds a tel URI with cleaned phone number', () {
    expect(buildDialUri('+91 98765-43210').toString(), 'tel:+919876543210');
    expect(buildDialUri(' (044) 2345 6789 ').toString(), 'tel:04423456789');
  });

  testWidgets('Call Client opens the phone dialer with tel URI', (
    tester,
  ) async {
    Uri? launchedUri;
    final booking = _booking();
    final repository = InMemoryBookingRepository(initialBookings: [booking]);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: BookingDetailsScreen(
          repository: repository,
          bookingId: booking.id,
          dialerLauncher: (uri) async {
            launchedUri = uri;
            return true;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final button = find.byKey(BookingDetailsScreen.callClientButtonKey);
    expect(button, findsOneWidget);
    expect(find.text('Call Client'), findsOneWidget);

    await tester.tap(button);
    await tester.pumpAndSettle();

    expect(launchedUri?.toString(), 'tel:+919876543210');
  });

  testWidgets('hides Call Client button when phone number is empty', (
    tester,
  ) async {
    final booking = _booking(phoneNumber: '   ');
    final repository = InMemoryBookingRepository(initialBookings: [booking]);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light(),
        home: BookingDetailsScreen(
          repository: repository,
          bookingId: booking.id,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(BookingDetailsScreen.callClientButtonKey),
      findsNothing,
    );
    expect(find.text('Call Client'), findsNothing);
  });
}
