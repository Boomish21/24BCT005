# Notifyloop

Notifyloop is a Flutter mobile app for event service providers. This milestone
delivers the provider dashboard and the bookings list.

## What's included

- **Dashboard** with the app name and four headline metrics: total bookings,
  advances received, outstanding balances and upcoming events.
- **Upcoming events** sorted soonest first, each showing the event date,
  countdown, amount still due (or "Paid in full") and customer.
- **Bookings** screen listing every booking with the event name, client name,
  event date, total amount and payment status (unpaid, advance paid, paid in
  full). Upcoming events come first, then past events most recent first.
- **Navigation** between Dashboard and Bookings with a Material 3 navigation
  bar; both screens read from the same `BookingRepository`.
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
overflow menu (⋮) on the Dashboard and choose **Clear all bookings** to see the
empty states on both tabs; tap **Load sample data** to restore the preview.

## Project structure

```text
lib/
  main.dart                         App entry point (sample data seeded here)
  app.dart                          MaterialApp with the Notifyloop theme
  home_shell.dart                   Bottom navigation between tabs
  core/
    formatters/formatters.dart      Money (INR), date and countdown formatting
    theme/app_theme.dart            Material 3 blue theme + card palette
    widgets/                        Shared card, tag, app bar and message widgets
  features/dashboard/
    data/booking_repository.dart    Repository interface + in-memory store
    data/sample_bookings.dart       Preview bookings with dates relative to today
    domain/booking.dart             Booking model (advance, outstanding, status)
    domain/dashboard_summary.dart   Totals + upcoming events derivation
    presentation/dashboard_screen.dart
    presentation/widgets/           Stat cards, events, clear menu, empty states
  features/bookings/
    domain/booking_list_order.dart  Upcoming-first, then past-most-recent order
    presentation/bookings_screen.dart
    presentation/widgets/booking_card.dart
```

Both screens depend on the `BookingRepository` interface, so a database or
API-backed implementation can replace `InMemoryBookingRepository` without
changing the UI.

## Checks

```sh
flutter analyze
flutter test
```
