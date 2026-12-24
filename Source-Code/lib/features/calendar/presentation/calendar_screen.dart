import 'package:material_ui/material_ui.dart';

import '../../../core/formatters/formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/centered_message.dart';
import '../../../core/widgets/notifyloop_app_bar.dart';
import '../../dashboard/data/booking_repository.dart';
import '../../dashboard/domain/booking.dart';
import '../../dashboard/presentation/widgets/empty_state.dart';
import '../../bookings/presentation/booking_details_screen.dart';
import '../../bookings/presentation/widgets/booking_card.dart';

/// Monthly event calendar backed by the shared [BookingRepository].
class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key, required this.repository});

  final BookingRepository repository;

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  static const _weekdayLabels = [
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  List<Booking>? _bookings;
  Object? _error;
  bool _isLoading = true;
  late DateTime _visibleMonth;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    _visibleMonth = DateTime(today.year, today.month);
    _selectedDate = today;
    _fetchBookings();
  }

  Future<void> _fetchBookings() async {
    try {
      final bookings = await widget.repository.fetchBookings();
      if (!mounted) return;
      setState(() {
        _bookings = List.unmodifiable(bookings);
        _error = null;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error;
        _isLoading = false;
      });
    }
  }

  Future<void> _reload() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    await _fetchBookings();
  }

  int _dayKey(DateTime date) => date.year * 10000 + date.month * 100 + date.day;

  bool _isSameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  void _changeMonth(int delta) {
    final next = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    final now = DateTime.now();
    setState(() {
      _visibleMonth = next;
      _selectedDate = (next.year == now.year && next.month == now.month)
          ? DateTime(now.year, now.month, now.day)
          : DateTime(next.year, next.month, 1);
    });
  }

  Future<void> _openBookingDetails(Booking booking) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BookingDetailsScreen(
          repository: widget.repository,
          bookingId: booking.id,
        ),
      ),
    );
    if (!mounted) return;
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const NotifyloopAppBar(),
      body: SafeArea(top: false, child: _buildBody()),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null || _bookings == null) {
      final colors = context.colors;
      return CenteredMessage(
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          iconColor: colors.onErrorContainer,
          iconBackground: colors.errorContainer,
          title: "Couldn't load your calendar",
          message:
              'Something went wrong while fetching your bookings. '
              'Please try again.',
          action: FilledButton.icon(
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ),
      );
    }

    final colors = context.colors;
    final textStyles = context.textStyles;
    final bookingsByDay = <int, List<Booking>>{};
    for (final booking in _bookings!) {
      bookingsByDay
          .putIfAbsent(_dayKey(booking.eventDate), () => <Booking>[])
          .add(booking);
    }
    final selectedEvents = bookingsByDay[_dayKey(_selectedDate)] ?? const [];
    final today = DateTime.now();

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Calendar',
                style: textStyles.headlineMedium?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Browse events by month, then tap a date to see its bookings.',
                style: textStyles.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              AppCard(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        IconButton(
                          tooltip: 'Previous month',
                          onPressed: () => _changeMonth(-1),
                          icon: const Icon(Icons.chevron_left_rounded),
                        ),
                        Expanded(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              formatMonthYear(_visibleMonth),
                              maxLines: 1,
                              style: textStyles.titleMedium?.copyWith(
                                color: colors.onSurface,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: 'Next month',
                          onPressed: () => _changeMonth(1),
                          icon: const Icon(Icons.chevron_right_rounded),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        for (final label in _weekdayLabels)
                          Expanded(
                            child: Center(
                              child: Text(
                                label,
                                style: textStyles.labelSmall?.copyWith(
                                  color: colors.onSurfaceVariant,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ..._buildMonthWeeks(bookingsByDay, today),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      formatEventDate(_selectedDate),
                      style: textStyles.titleLarge?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  if (selectedEvents.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        '${selectedEvents.length}',
                        style: textStyles.labelMedium?.copyWith(
                          color: colors.onPrimaryContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 14),
              if (selectedEvents.isEmpty)
                const EmptyState(
                  compact: true,
                  icon: Icons.event_busy_rounded,
                  title: 'No events on this date',
                  message:
                      'Pick another highlighted date or move to a different '
                      'month to see scheduled events.',
                )
              else
                for (final event in selectedEvents)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: BookingCard(
                      booking: event,
                      onTap: () => _openBookingDetails(event),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildMonthWeeks(
    Map<int, List<Booking>> bookingsByDay,
    DateTime today,
  ) {
    final firstDay = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final daysInMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    ).day;
    final leadingBlanks = firstDay.weekday - 1;
    final totalCells = ((leadingBlanks + daysInMonth + 6) ~/ 7) * 7;

    final weeks = <Widget>[];
    for (var start = 0; start < totalCells; start += 7) {
      final children = <Widget>[];
      for (var offset = 0; offset < 7; offset++) {
        final dayNumber = start + offset - leadingBlanks + 1;
        if (dayNumber < 1 || dayNumber > daysInMonth) {
          children.add(const Expanded(child: SizedBox(height: 46)));
        } else {
          final date = DateTime(
            _visibleMonth.year,
            _visibleMonth.month,
            dayNumber,
          );
          final eventCount = bookingsByDay[_dayKey(date)]?.length ?? 0;
          children.add(
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 1.5),
                child: _CalendarDayCell(
                  date: date,
                  isSelected: _isSameDay(date, _selectedDate),
                  isToday: _isSameDay(date, today),
                  eventCount: eventCount,
                  onTap: () => setState(() => _selectedDate = date),
                ),
              ),
            ),
          );
        }
      }
      weeks.add(
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Row(children: children),
        ),
      );
    }
    return weeks;
  }
}

class _CalendarDayCell extends StatelessWidget {
  const _CalendarDayCell({
    required this.date,
    required this.isSelected,
    required this.isToday,
    required this.eventCount,
    required this.onTap,
  });

  final DateTime date;
  final bool isSelected;
  final bool isToday;
  final int eventCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final background = isSelected
        ? colors.primary
        : isToday
        ? colors.primaryContainer
        : Colors.transparent;
    final foreground = isSelected
        ? colors.onPrimary
        : isToday
        ? colors.onPrimaryContainer
        : colors.onSurface;
    final dotColor = isSelected ? colors.onPrimary : colors.primary;
    final eventLabel = eventCount == 1 ? '1 event' : '$eventCount events';

    return Semantics(
      button: true,
      selected: isSelected,
      label: '${formatEventDate(date)}, $eventLabel',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          height: 46,
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '${date.day}',
                style: textStyles.labelMedium?.copyWith(
                  color: foreground,
                  fontWeight: isSelected || isToday
                      ? FontWeight.w800
                      : FontWeight.w600,
                ),
              ),
              const SizedBox(height: 3),
              SizedBox(
                height: 5,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < (eventCount > 3 ? 3 : eventCount); i++)
                      Container(
                        width: 4,
                        height: 4,
                        margin: const EdgeInsets.symmetric(horizontal: 1),
                        decoration: BoxDecoration(
                          color: dotColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
