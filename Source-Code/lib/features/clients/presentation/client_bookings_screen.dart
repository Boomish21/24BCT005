import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/centered_message.dart';
import '../../../core/widgets/notifyloop_app_bar.dart';
import '../../bookings/presentation/booking_details_screen.dart';
import '../../bookings/presentation/widgets/booking_card.dart';
import '../../dashboard/data/booking_repository.dart';
import '../../dashboard/domain/booking.dart';
import '../../dashboard/presentation/widgets/empty_state.dart';
import '../domain/client_directory.dart';
import 'widgets/client_summary_card.dart';

/// Shows one client's contact summary and their bookings.
class ClientBookingsScreen extends StatefulWidget {
  const ClientBookingsScreen({
    super.key,
    required this.repository,
    required this.groupKey,
    this.initialClient,
  });

  final BookingRepository repository;
  final String groupKey;
  final ClientSummary? initialClient;

  /// Key for the card of the booking with [bookingId].
  static Key bookingKey(String bookingId) => Key('client-booking-$bookingId');

  @override
  State<ClientBookingsScreen> createState() => _ClientBookingsScreenState();
}

class _ClientBookingsScreenState extends State<ClientBookingsScreen> {
  ClientSummary? _client;
  Object? _error;
  late bool _isLoading;

  @override
  void initState() {
    super.initState();
    _client = widget.initialClient;
    _isLoading = widget.initialClient == null;
    _fetchClient();
  }

  Future<void> _fetchClient() async {
    try {
      final bookings = await widget.repository.fetchBookings();
      if (!mounted) return;
      final directory = ClientDirectory.fromBookings(bookings);
      setState(() {
        _client = directory.findByGroupKey(widget.groupKey);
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
    await _fetchClient();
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

    final client = _client;
    if (_error != null) {
      final colors = context.colors;
      return CenteredMessage(
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          iconColor: colors.onErrorContainer,
          iconBackground: colors.errorContainer,
          title: "Couldn't load this client",
          message:
              'Something went wrong while fetching their bookings. '
              'Please try again.',
          action: FilledButton.icon(
            onPressed: _reload,
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Try again'),
          ),
        ),
      );
    }

    if (client == null) {
      return CenteredMessage(
        child: EmptyState(
          icon: Icons.people_outline_rounded,
          title: 'Client not found',
          message:
              "This client's bookings may have been edited or removed. "
              'Go back to see the latest clients.',
          action: FilledButton.icon(
            onPressed: () => Navigator.of(context).maybePop(),
            icon: const Icon(Icons.arrow_back_rounded),
            label: const Text('Back to clients'),
          ),
        ),
      );
    }

    return _ClientBookingsContent(
      client: client,
      onOpenBooking: _openBookingDetails,
    );
  }
}

class _ClientBookingsContent extends StatelessWidget {
  const _ClientBookingsContent({
    required this.client,
    required this.onOpenBooking,
  });

  final ClientSummary client;
  final ValueChanged<Booking> onOpenBooking;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;
    final bookingCount = client.totalBookings;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ClientSummaryCard(client: client),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Bookings',
                      style: textStyles.titleLarge?.copyWith(
                        color: colors.onSurface,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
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
                      '$bookingCount',
                      style: textStyles.labelMedium?.copyWith(
                        color: colors.onPrimaryContainer,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              for (final booking in client.bookings)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: BookingCard(
                    key: ClientBookingsScreen.bookingKey(booking.id),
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
