import 'package:material_ui/material_ui.dart';

import '../../../core/formatters/formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_card.dart';
import '../../../core/widgets/centered_message.dart';
import '../../../core/widgets/notifyloop_app_bar.dart';
import '../../dashboard/data/booking_repository.dart';
import '../../dashboard/presentation/widgets/empty_state.dart';
import '../domain/monthly_business_summary.dart';
import 'widgets/monthly_summary_grid.dart';

/// Monthly totals for bookings grouped by the month of their event date.
class MonthlySummaryScreen extends StatefulWidget {
  const MonthlySummaryScreen({
    super.key,
    required this.repository,
    this.initialMonth,
  });

  final BookingRepository repository;

  /// Month to show first; defaults to the current month.
  final DateTime? initialMonth;

  static const previousMonthButtonKey = Key('monthly-summary-previous-month');
  static const nextMonthButtonKey = Key('monthly-summary-next-month');
  static const monthLabelKey = Key('monthly-summary-month-label');
  static const emptyStateKey = Key('monthly-summary-empty');

  @override
  State<MonthlySummaryScreen> createState() => _MonthlySummaryScreenState();
}

class _MonthlySummaryScreenState extends State<MonthlySummaryScreen> {
  late DateTime _selectedMonth;
  Map<DateTime, MonthlyBusinessSummary> _summaries = const {};
  Object? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _selectedMonth = _monthStart(widget.initialMonth ?? DateTime.now());
    _fetchSummaries();
  }

  Future<void> _fetchSummaries() async {
    try {
      final bookings = await widget.repository.fetchBookings();
      if (!mounted) return;
      setState(() {
        _summaries = MonthlyBusinessSummary.groupByMonth(bookings);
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
    await _fetchSummaries();
  }

  void _showPreviousMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    });
  }

  void _showNextMonth() {
    setState(() {
      _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    });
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

    if (_error != null) {
      final colors = context.colors;
      return CenteredMessage(
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          iconColor: colors.onErrorContainer,
          iconBackground: colors.errorContainer,
          title: "Couldn't load your monthly summary",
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

    final summary =
        _summaries[_selectedMonth] ??
        MonthlyBusinessSummary.empty(month: _selectedMonth);
    return _MonthlySummaryContent(
      summary: summary,
      onPreviousMonth: _showPreviousMonth,
      onNextMonth: _showNextMonth,
    );
  }
}

class _MonthlySummaryContent extends StatelessWidget {
  const _MonthlySummaryContent({
    required this.summary,
    required this.onPreviousMonth,
    required this.onNextMonth,
  });

  final MonthlyBusinessSummary summary;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final monthName = formatMonthYear(summary.month);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Monthly summary',
                style: textStyles.headlineMedium?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Bookings and payments grouped by their event date month.',
                style: textStyles.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              _MonthSelector(
                month: summary.month,
                onPreviousMonth: onPreviousMonth,
                onNextMonth: onNextMonth,
              ),
              const SizedBox(height: 20),
              if (summary.hasBookings)
                MonthlySummaryGrid(summary: summary)
              else
                EmptyState(
                  key: MonthlySummaryScreen.emptyStateKey,
                  compact: true,
                  icon: Icons.event_busy_rounded,
                  title: 'No bookings in $monthName',
                  message:
                      'There are no events with an event date in this month. '
                      'Use the arrows above to check another month.',
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _MonthSelector extends StatelessWidget {
  const _MonthSelector({
    required this.month,
    required this.onPreviousMonth,
    required this.onNextMonth,
  });

  final DateTime month;
  final VoidCallback onPreviousMonth;
  final VoidCallback onNextMonth;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;

    return AppCard(
      padding: const EdgeInsets.all(8),
      child: Row(
        children: [
          IconButton(
            key: MonthlySummaryScreen.previousMonthButtonKey,
            tooltip: 'Previous month',
            onPressed: onPreviousMonth,
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formatMonthYear(month),
                  key: MonthlySummaryScreen.monthLabelKey,
                  maxLines: 1,
                  style: textStyles.titleMedium?.copyWith(
                    color: colors.onSurface,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
            ),
          ),
          IconButton(
            key: MonthlySummaryScreen.nextMonthButtonKey,
            tooltip: 'Next month',
            onPressed: onNextMonth,
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

DateTime _monthStart(DateTime value) => DateTime(value.year, value.month);
