import 'package:material_ui/material_ui.dart';

import '../../../core/formatters/formatters.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/centered_message.dart';
import '../../../core/widgets/notifyloop_app_bar.dart';
import '../../dashboard/data/booking_repository.dart';
import '../../dashboard/data/sample_bookings.dart';
import '../../dashboard/domain/booking.dart';
import '../../dashboard/presentation/widgets/empty_state.dart';
import '../domain/booking_filter.dart';
import '../domain/booking_list_order.dart';
import '../domain/booking_search.dart';
import '../domain/booking_sort.dart';
import 'booking_details_screen.dart';
import 'booking_form_screen.dart';
import 'widgets/booking_card.dart';

/// Lists every booking with its client, event date, total amount and payment
/// status, with live search by client, event name or booking id, filtering by
/// payment status and sorting.
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key, required this.repository});

  final BookingRepository repository;

  static const searchFieldKey = Key('bookings-search-field');
  static const clearSearchButtonKey = Key('bookings-clear-search');
  static const dateRangeButtonKey = Key('bookings-date-range-button');
  static const clearDateFilterButtonKey = Key('bookings-clear-date-filter');
  static const sortMenuButtonKey = Key('bookings-sort-menu');

  /// Key for the payment status filter chip for [filter].
  static Key filterChipKey(BookingPaymentFilter filter) =>
      Key('bookings-filter-${filter.name}');

  /// Key for the sort option menu item for [option].
  static Key sortOptionKey(BookingSortOption option) =>
      Key('bookings-sort-${option.name}');

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  List<Booking>? _bookings;
  Object? _error;
  bool _isLoading = true;
  final _searchController = TextEditingController();
  String _searchQuery = '';
  BookingPaymentFilter _paymentFilter = BookingPaymentFilter.all;
  DateTimeRange? _dateRange;
  BookingSortOption _sortOption = BookingSortOption.defaultOrder;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _onSearchChanged(String value) {
    setState(() => _searchQuery = value);
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _searchQuery = '');
  }

  void _selectPaymentFilter(BookingPaymentFilter filter) {
    if (_paymentFilter == filter) return;
    setState(() => _paymentFilter = filter);
  }

  void _clearPaymentFilter() {
    if (_paymentFilter == BookingPaymentFilter.all) return;
    setState(() => _paymentFilter = BookingPaymentFilter.all);
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: DateTime(now.year + 10, 12, 31),
      initialDateRange: _dateRange,
      helpText: 'Select event date range',
    );
    if (picked == null || !mounted) return;
    setState(() => _dateRange = picked);
  }

  void _clearDateFilter() {
    if (_dateRange == null) return;
    setState(() => _dateRange = null);
  }

  void _selectSortOption(BookingSortOption option) {
    if (_sortOption == option) return;
    setState(() => _sortOption = option);
  }

  @override
  void initState() {
    super.initState();
    _fetchBookings();
  }

  Future<void> _fetchBookings() async {
    try {
      final bookings = await widget.repository.fetchBookings();
      if (!mounted) return;
      setState(() {
        _bookings = sortBookingsForList(bookings);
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

  Future<void> _loadSampleData() async {
    try {
      await widget.repository.replaceAll(sampleBookings());
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Couldn't update your bookings. Please try again."),
        ),
      );
      return;
    }
    if (!mounted) return;
    await _reload();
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

  Future<void> _openBookingForm() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BookingFormScreen(repository: widget.repository),
      ),
    );
    if (!mounted || saved != true) return;
    await _reload();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const NotifyloopAppBar(),
      body: SafeArea(top: false, child: _buildBody()),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'new-booking-bookings',
        onPressed: _openBookingForm,
        icon: const Icon(Icons.add_rounded),
        label: const Text('New booking'),
      ),
    );
  }

  Widget _buildBody() {
    final bookings = _bookings;

    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null || bookings == null) {
      final colors = context.colors;
      return CenteredMessage(
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          iconColor: colors.onErrorContainer,
          iconBackground: colors.errorContainer,
          title: "Couldn't load your bookings",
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

    if (bookings.isEmpty) {
      return CenteredMessage(
        child: EmptyState(
          icon: Icons.event_note_rounded,
          title: 'No bookings yet',
          message:
              'Client bookings will appear here with their event date, '
              'total amount and payment status.',
          action: FilledButton.icon(
            onPressed: _loadSampleData,
            icon: const Icon(Icons.auto_awesome_rounded),
            label: const Text('Load sample data'),
          ),
        ),
      );
    }

    return _BookingsContent(
      results: sortBookings(
        filterBookingsByDateRange(
          filterBookingsByPaymentStatus(
            searchBookings(bookings, _searchQuery),
            _paymentFilter,
          ),
          startDate: _dateRange?.start,
          endDate: _dateRange?.end,
        ),
        option: _sortOption,
      ),
      searchController: _searchController,
      searchQuery: _searchQuery,
      paymentFilter: _paymentFilter,
      dateRange: _dateRange,
      sortOption: _sortOption,
      onSearchChanged: _onSearchChanged,
      onClearSearch: _clearSearch,
      onFilterSelected: _selectPaymentFilter,
      onClearFilter: _clearPaymentFilter,
      onPickDateRange: _pickDateRange,
      onClearDateFilter: _clearDateFilter,
      onSortSelected: _selectSortOption,
      onOpenBooking: _openBookingDetails,
    );
  }
}

class _BookingsContent extends StatelessWidget {
  const _BookingsContent({
    required this.results,
    required this.searchController,
    required this.searchQuery,
    required this.paymentFilter,
    required this.dateRange,
    required this.sortOption,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onFilterSelected,
    required this.onClearFilter,
    required this.onPickDateRange,
    required this.onClearDateFilter,
    required this.onSortSelected,
    required this.onOpenBooking,
  });

  final List<Booking> results;
  final TextEditingController searchController;
  final String searchQuery;
  final BookingPaymentFilter paymentFilter;
  final DateTimeRange? dateRange;
  final BookingSortOption sortOption;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<BookingPaymentFilter> onFilterSelected;
  final VoidCallback onClearFilter;
  final VoidCallback onPickDateRange;
  final VoidCallback onClearDateFilter;
  final ValueChanged<BookingSortOption> onSortSelected;
  final ValueChanged<Booking> onOpenBooking;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final trimmedQuery = searchQuery.trim();
    final hasQuery = trimmedQuery.isNotEmpty;
    final hasFilter = paymentFilter != BookingPaymentFilter.all;
    final hasDateFilter = dateRange != null;

    final String emptyMessage;
    if (hasQuery && hasFilter && hasDateFilter) {
      emptyMessage =
          'No bookings match "$trimmedQuery" with the ${paymentFilter.label} '
          'payment status in the selected date range.';
    } else if (hasDateFilter && hasQuery) {
      emptyMessage =
          'No bookings match "$trimmedQuery" in the selected date range.';
    } else if (hasDateFilter && hasFilter) {
      emptyMessage =
          'No bookings match the ${paymentFilter.label} payment status '
          'in the selected date range.';
    } else if (hasDateFilter) {
      emptyMessage =
          'No bookings fall within the selected event date range. '
          'Try different dates or clear the date filter.';
    } else if (hasQuery && hasFilter) {
      emptyMessage =
          'No bookings match "$trimmedQuery" with the ${paymentFilter.label} '
          'payment status. Try a different search or payment status.';
    } else if (hasFilter) {
      emptyMessage =
          'No bookings match the ${paymentFilter.label} payment status. '
          'Try a different payment status.';
    } else {
      emptyMessage =
          'No bookings match "$trimmedQuery". Try a different client name, '
          'event name or booking ID.';
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 96),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Bookings',
                      style: textStyles.headlineMedium?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.8,
                      ),
                    ),
                  ),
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
                      '${results.length}',
                      style: textStyles.labelMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Search and filter client bookings; upcoming events first.',
                style: textStyles.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 16),
              _BookingSearchBar(
                controller: searchController,
                query: searchQuery,
                onChanged: onSearchChanged,
                onClear: onClearSearch,
              ),
              const SizedBox(height: 12),
              _PaymentStatusFilterBar(
                selected: paymentFilter,
                onSelected: onFilterSelected,
              ),
              const SizedBox(height: 12),
              _DateRangeFilterBar(
                dateRange: dateRange,
                onPick: onPickDateRange,
                onClear: onClearDateFilter,
              ),
              const SizedBox(height: 12),
              _BookingSortMenu(
                selected: sortOption,
                onSelected: onSortSelected,
              ),
              const SizedBox(height: 20),
              if (results.isEmpty)
                EmptyState(
                  compact: true,
                  icon: Icons.search_off_rounded,
                  title: 'No bookings found',
                  message: emptyMessage,
                  action: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (hasQuery)
                        OutlinedButton.icon(
                          onPressed: onClearSearch,
                          icon: const Icon(Icons.close_rounded, size: 18),
                          label: const Text('Clear search'),
                        ),
                      if (hasFilter)
                        OutlinedButton.icon(
                          onPressed: onClearFilter,
                          icon: const Icon(
                            Icons.filter_alt_off_rounded,
                            size: 18,
                          ),
                          label: const Text('Clear filter'),
                        ),
                      if (hasDateFilter)
                        OutlinedButton.icon(
                          onPressed: onClearDateFilter,
                          icon: const Icon(Icons.event_busy_rounded, size: 18),
                          label: const Text('Clear Date Filter'),
                        ),
                    ],
                  ),
                )
              else
                for (final booking in results)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: BookingCard(
                      booking: booking,
                      onTap: () => onOpenBooking(booking),
                    ),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookingSearchBar extends StatelessWidget {
  const _BookingSearchBar({
    required this.controller,
    required this.query,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final String query;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final palette = context.palette;
    final textStyles = context.textStyles;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: palette.cardBorder),
    );

    return TextField(
      key: BookingsScreen.searchFieldKey,
      controller: controller,
      onChanged: onChanged,
      textInputAction: TextInputAction.search,
      autocorrect: false,
      style: textStyles.bodyLarge?.copyWith(color: colors.onSurface),
      cursorColor: colors.primary,
      decoration: InputDecoration(
        hintText: 'Search client, event or booking ID',
        hintStyle: textStyles.bodyMedium?.copyWith(
          color: colors.onSurfaceVariant,
          fontWeight: FontWeight.w500,
        ),
        prefixIcon: Icon(
          Icons.search_rounded,
          size: 22,
          color: colors.onSurfaceVariant,
        ),
        suffixIcon: query.isEmpty
            ? null
            : IconButton(
                key: BookingsScreen.clearSearchButtonKey,
                tooltip: 'Clear search',
                onPressed: onClear,
                icon: Icon(
                  Icons.close_rounded,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
              ),
        filled: true,
        fillColor: palette.card,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        border: border,
        enabledBorder: border,
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: colors.primary, width: 1.6),
        ),
      ),
    );
  }
}

class _PaymentStatusFilterBar extends StatelessWidget {
  const _PaymentStatusFilterBar({
    required this.selected,
    required this.onSelected,
  });

  final BookingPaymentFilter selected;
  final ValueChanged<BookingPaymentFilter> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final palette = context.palette;
    final textStyles = context.textStyles;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Payment status',
          style: textStyles.labelLarge?.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final filter in BookingPaymentFilter.values)
              ChoiceChip(
                key: BookingsScreen.filterChipKey(filter),
                label: Text(filter.label),
                selected: filter == selected,
                onSelected: (_) => onSelected(filter),
                showCheckmark: false,
                selectedColor: colors.primaryContainer,
                backgroundColor: palette.card,
                side: BorderSide(
                  color: filter == selected
                      ? colors.primary
                      : palette.cardBorder,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(999),
                ),
                labelStyle: textStyles.labelLarge?.copyWith(
                  color: filter == selected
                      ? colors.onPrimaryContainer
                      : colors.onSurfaceVariant,
                  fontWeight: filter == selected
                      ? FontWeight.w800
                      : FontWeight.w600,
                ),
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                visualDensity: VisualDensity.compact,
                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
          ],
        ),
      ],
    );
  }
}

class _DateRangeFilterBar extends StatelessWidget {
  const _DateRangeFilterBar({
    required this.dateRange,
    required this.onPick,
    required this.onClear,
  });

  final DateTimeRange? dateRange;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final palette = context.palette;
    final textStyles = context.textStyles;
    final range = dateRange;
    final label = range == null
        ? 'Event dates: Any date'
        : '${formatEventDate(range.start)} – ${formatEventDate(range.end)}';

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          key: BookingsScreen.dateRangeButtonKey,
          onPressed: onPick,
          style: OutlinedButton.styleFrom(
            backgroundColor: range == null
                ? palette.card
                : colors.primaryContainer,
            foregroundColor: range == null
                ? colors.onSurface
                : colors.onPrimaryContainer,
            side: BorderSide(
              color: range == null ? palette.cardBorder : colors.primary,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            textStyle: textStyles.labelLarge?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          icon: const Icon(Icons.date_range_rounded, size: 18),
          label: Text(label),
        ),
        if (range != null)
          TextButton.icon(
            key: BookingsScreen.clearDateFilterButtonKey,
            onPressed: onClear,
            icon: const Icon(Icons.close_rounded, size: 18),
            label: const Text('Clear Date Filter'),
          ),
      ],
    );
  }
}

class _BookingSortMenu extends StatelessWidget {
  const _BookingSortMenu({required this.selected, required this.onSelected});

  final BookingSortOption selected;
  final ValueChanged<BookingSortOption> onSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final palette = context.palette;
    final textStyles = context.textStyles;

    return PopupMenuButton<BookingSortOption>(
      key: BookingsScreen.sortMenuButtonKey,
      tooltip: 'Sort bookings',
      position: PopupMenuPosition.under,
      initialValue: selected,
      onSelected: onSelected,
      itemBuilder: (context) => [
        for (final option in BookingSortOption.values)
          PopupMenuItem<BookingSortOption>(
            key: BookingsScreen.sortOptionKey(option),
            value: option,
            child: Row(
              children: [
                Icon(
                  option == selected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 20,
                  color: option == selected
                      ? colors.primary
                      : colors.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Flexible(
                  child: Text(
                    option.label,
                    style: textStyles.labelLarge?.copyWith(
                      color: colors.onSurface,
                      fontWeight: option == selected
                          ? FontWeight.w800
                          : FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.cardBorder),
        ),
        child: Row(
          children: [
            Icon(Icons.sort_rounded, size: 20, color: colors.primary),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'Sort: ${selected.label}',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: textStyles.labelLarge?.copyWith(
                  color: colors.onSurface,
                  fontWeight: FontWeight.w700,
                  height: 1.25,
                ),
              ),
            ),
            const SizedBox(width: 6),
            Icon(Icons.arrow_drop_down_rounded, color: colors.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
