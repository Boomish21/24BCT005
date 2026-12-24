# Notifyloop

Notifyloop is a Flutter mobile app for event service providers. This first
milestone delivers the provider dashboard.

## What's included

- **Dashboard** with the app name and four headline metrics: total bookings,
  advances received, outstanding balances and upcoming events.
- **Upcoming events** sorted soonest first, each showing the event date,
  countdown, amount still due (or "Paid in full") and customer.
- **Empty states** when there are no bookings yet, when there are no upcoming
  events, and when loading fails.
- **Material 3** styling with a professional blue theme (light and dark),
  teal for received payments and amber for outstanding balances.

## Running the app

```sh
flutter pub get
flutter run
```

Booking creation is not built yet, so the first run is seeded with sample
bookings in `lib/features/dashboard/data/sample_bookings.dart`. Open the
overflow menu (⋮) and choose **Clear all bookings** to see the empty state;
tap **Load sample data** to restore the preview.

## Project structure

```text
lib/
  main.dart                         App entry point (sample data seeded here)
  app.dart                          MaterialApp with the Notifyloop theme
  core/
    formatters/formatters.dart      Money (INR), date and countdown formatting
    theme/app_theme.dart            Material 3 blue theme + card palette
    widgets/app_card.dart           Shared rounded card surface
  features/dashboard/
    data/booking_repository.dart    Repository interface + in-memory store
    data/sample_bookings.dart       Preview bookings with dates relative to today
    domain/booking.dart             Booking model (advance, outstanding)
    domain/dashboard_summary.dart   Totals + upcoming events derivation
    presentation/dashboard_screen.dart
    presentation/widgets/           App bar, stat cards, events, empty states
```

The dashboard depends on the `BookingRepository` interface, so a database or
API-backed implementation can replace `InMemoryBookingRepository` without
changing the UI.

## Checks

```sh
flutter analyze
flutter test
```
