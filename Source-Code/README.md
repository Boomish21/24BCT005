# Notifyloop

Notifyloop is a Flutter mobile app for event service providers. This milestone
delivers the provider dashboard, bookings list with search, payment status
filter and sorting, new booking form, booking editing and deletion, payments,
a client directory built from existing bookings, a monthly business summary,
an event calendar and a balance due tracker.

## What's included

- **Dashboard** with the app name and four headline metrics: total bookings,
  advances received, outstanding balances and upcoming events, plus a
  **Monthly summary** button.
- **Monthly business summary** opened from the Dashboard, grouped by the event
  date month. Shows total bookings, total booking value, total amount paid and
  total outstanding balance for the selected month, with previous and next
  month controls and an empty state for months without bookings.
- **Upcoming events** sorted soonest first, each showing the event date,
  countdown, amount still due (or "Paid in full") and customer.
- **Bookings** screen listing every booking with the event name, client name,
  event date, total amount and payment status (unpaid, advance paid, paid in
  full). Upcoming events come first, then past events most recent first.
- **Search bookings** from the Bookings screen by client name, event name or
  booking ID. Results update as you type, matches are case-insensitive, a
  clear button resets the search, and the existing booking order and navigation
  to booking details are kept. A "No bookings found" message appears when
  nothing matches.
- **Payment status filter** on the Bookings screen with All, Unpaid, Advance
  Paid and Paid in Full choices. It combines with the search query, keeps the
  existing booking order, and shows an empty state with clear actions when no
  bookings match.
- **Sort bookings** on the Bookings screen by Default order, Event date,
  Balance due date, Highest outstanding balance or Lowest outstanding balance.
  Sorting works with the active search and payment status filter, and the
  selected sort stays active after returning from booking details.
- **Client directory** on the Clients tab, built from existing bookings and
  grouped by phone number (ignoring spaces, dashes and parentheses) or by
  client name when no phone number exists. Each client shows their name, phone
  number, total bookings and total outstanding balance. Tap a client to see
  their bookings and tap a booking to open the existing details screen; totals
  refresh after edits, payments or deletions.
- **Navigation** between Dashboard, Bookings, Clients, Calendar and the Due
  tracker with a Material 3 navigation bar; all screens read from the same
  `BookingRepository`.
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
- **Edit booking** from the booking details screen to update the client name,
  phone number, event name, event date, total amount and balance due date.
  Existing payments and payment history are kept, and the total cannot be set
  below the amount already paid. Saving refreshes the Dashboard, Bookings and
  Calendar.
- **Delete booking** from the booking details screen with a confirmation
  dialog. Cancelling leaves the booking untouched; confirming removes it and
  its payment history from local storage and refreshes the Dashboard, Bookings
  and Calendar.
- **Event calendar** showing bookings on their event dates in a monthly grid.
  Move between months, tap a date to see that day's bookings, or tap an event
  to open its booking details. Dates without events show an empty state.
- **Balance due tracker** grouping outstanding balances into Overdue, Due
  Today and Due Soon (within the next 7 days). Each row shows the client,
  event, outstanding amount and balance due date; tap a row to open the
  existing booking details screen. Paid bookings and balances due later are
  left out, and the tracker refreshes after edits, payments or deletions.
- **Empty states** when there are no bookings yet, when there are no clients,
  when a client's last booking is removed, when a month has no bookings, when
  a search or payment status filter has no matches, when there are no upcoming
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
Dashboard or Bookings tab to add a booking, search the Bookings tab by client,
event name or booking ID, filter it by payment status and choose a sort order,
open a booking to edit or delete its details or record a payment, tap
**Monthly summary** on the Dashboard to review monthly totals, open the
Clients tab to browse clients grouped by phone number or name and drill into
a client's bookings, open the Calendar tab to browse events by month, or open
the Due tracker tab to follow up on overdue and upcoming balances. Open the
overflow menu (⋮) on the Dashboard and choose **Clear all bookings** to see
the empty states; tap **Load sample data** to restore the preview.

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
    domain/booking_search.dart      Case-insensitive client, event and id search
    domain/booking_filter.dart      Payment status filtering (All + 3 statuses)
    domain/booking_sort.dart        Sort options for dates and outstanding amounts
    presentation/booking_details_screen.dart
    presentation/booking_form_screen.dart
    presentation/edit_booking_screen.dart
    presentation/record_payment_screen.dart
    presentation/bookings_screen.dart
    presentation/widgets/booking_card.dart
    presentation/widgets/payment_status_tag.dart
  features/monthly_summary/
    domain/monthly_business_summary.dart  Monthly grouping + business totals
    presentation/monthly_summary_screen.dart  Month controls + summary screen
    presentation/widgets/monthly_summary_grid.dart  Four monthly metric cards
  features/clients/
    domain/client_directory.dart     Grouping by phone or name + client totals
    presentation/clients_screen.dart  Client directory with empty and error states
    presentation/client_bookings_screen.dart  One client's summary + bookings
    presentation/widgets/client_summary_card.dart  Client contact and balance card
  features/calendar/
    presentation/calendar_screen.dart  Monthly event calendar + day event list
  features/balance_due/
    domain/balance_due_tracker.dart  Overdue, due today and due soon grouping
    presentation/balance_due_screen.dart  Balance due tracker screen
```

All screens depend on the `BookingRepository` interface, so a database or
API-backed implementation can replace `InMemoryBookingRepository` without
changing the UI.

## Checks

```sh
flutter analyze
flutter test
```
