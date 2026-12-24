# Notifyloop

Notifyloop is a Flutter mobile app for event service providers. This milestone
delivers the provider dashboard, bookings list, new booking form, payments and
an event calendar.

## What's included

- **Dashboard** with the app name and four headline metrics: total bookings,
  advances received, outstanding balances and upcoming events.
- **Upcoming events** sorted soonest first, each showing the event date,
  countdown, amount still due (or "Paid in full") and customer.
- **Bookings** screen listing every booking with the event name, client name,
  event date, total amount and payment status (unpaid, advance paid, paid in
  full). Upcoming events come first, then past events most recent first.
- **Navigation** between Dashboard, Bookings and Calendar with a Material 3
  navigation bar; all screens read from the same `BookingRepository`.
- **Persistent local storage** using `shared_preferences`, so bookings and
  clear/sample data choices survive closing and reopening the app on Android,
  web and desktop. Sample bookings are seeded only on the very first launch and
  are never duplicated.
- **New booking form** to add a client, phone number, event name, event date,
  total amount, advance paid and balance due date. Required fields and payment
  amounts are validated, the outstanding balance is calculated as you type,
  and saving updates both the Dashboard and Bookings screens.
- **Booking details and payments** opened from any booking in the Bookings
  list. Record a payment with amount, date and optional notes; overpayments
  are blocked, balances and status update automatically, and payment history
  is persisted with the booking.
- **Event calendar** showing bookings on their event dates in a monthly grid.
  Move between months, tap a date to see that day's bookings, or tap an event
  to open its booking details. Dates without events show an empty state.
- **Empty states** when there are no bookings yet, when there are no upcoming
  events, and when loading fails.
- **Material 3** styling with a professional blue theme (light and dark),
  teal for received payments and amber for outstanding balances.

## Running the app

```sh
flutter pub get
flutter run
```

The first launch is seeded with sample bookings in
`lib/features/dashboard/data/sample_bookings.dart` and saves them locally.
Later launches load the saved bookings. Use the **New booking** button on the
Dashboard or Bookings tab to add a booking, open a booking to record a payment,
or open the Calendar tab to browse events by month. Open the overflow menu (⋮)
on the Dashboard and choose **Clear all bookings** to see the empty states; tap
**Load sample data** to restore the preview.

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
    data/local_booking_repository.dart  SharedPreferences-backed persistence
    data/sample_bookings.dart       Preview bookings with dates relative to today
    domain/booking.dart             Booking model (advance, outstanding, status)
    domain/dashboard_summary.dart   Totals + upcoming events derivation
    presentation/dashboard_screen.dart
    presentation/widgets/           Stat cards, events, clear menu, empty states
  features/bookings/
    domain/booking_list_order.dart  Upcoming-first, then past-most-recent order
    presentation/booking_details_screen.dart
    presentation/booking_form_screen.dart
    presentation/record_payment_screen.dart
    presentation/bookings_screen.dart
    presentation/widgets/booking_card.dart
    presentation/widgets/payment_status_tag.dart
  features/calendar/
    presentation/calendar_screen.dart  Monthly event calendar + day event list
```

All screens depend on the `BookingRepository` interface, so a database or
API-backed implementation can replace `InMemoryBookingRepository` without
changing the UI.

## Checks

```sh
flutter analyze
flutter test
```
