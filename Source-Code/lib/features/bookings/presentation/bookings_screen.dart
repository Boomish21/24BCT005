import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/centered_message.dart';
import '../../../core/widgets/notifyloop_app_bar.dart';
import '../../dashboard/data/booking_repository.dart';
import '../../dashboard/data/sample_bookings.dart';
import '../../dashboard/domain/booking.dart';
import '../../dashboard/presentation/widgets/empty_state.dart';
import '../domain/booking_list_order.dart';
import 'booking_details_screen.dart';
import 'booking_form_screen.dart';
import 'widgets/booking_card.dart';

/// Lists every booking with its client, event date, total amount and payment
/// status.
class BookingsScreen extends StatefulWidget {
  const BookingsScreen({super.key, required this.repository});

  final BookingRepository repository;

  @override
  State<BookingsScreen> createState() => _BookingsScreenState();
}

class _BookingsScreenState extends State<BookingsScreen> {
  List<Booking>? _bookings;
  Object? _error;
  bool _isLoading = true;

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
      bookings: bookings,
      onOpenBooking: _openBookingDetails,
    );
  }
}

class _BookingsContent extends StatelessWidget {
  const _BookingsContent({required this.bookings, required this.onOpenBooking});

  final List<Booking> bookings;
  final ValueChanged<Booking> onOpenBooking;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;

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
                      '${bookings.length}',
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
                'All client bookings, with upcoming events first.',
                style: textStyles.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              for (final booking in bookings)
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
