import 'package:material_ui/material_ui.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/centered_message.dart';
import '../../../core/widgets/notifyloop_app_bar.dart';
import '../../dashboard/data/booking_repository.dart';
import '../../dashboard/presentation/widgets/empty_state.dart';
import '../domain/client_directory.dart';
import 'client_bookings_screen.dart';
import 'widgets/client_summary_card.dart';

/// Lists clients derived from the shared bookings repository.
class ClientsScreen extends StatefulWidget {
  const ClientsScreen({super.key, required this.repository});

  final BookingRepository repository;

  /// Key for the tappable card of the client with [groupKey].
  static Key clientKey(String groupKey) => Key('client-card-$groupKey');

  @override
  State<ClientsScreen> createState() => _ClientsScreenState();
}

class _ClientsScreenState extends State<ClientsScreen> {
  ClientDirectory? _directory;
  Object? _error;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchClients();
  }

  Future<void> _fetchClients() async {
    try {
      final bookings = await widget.repository.fetchBookings();
      if (!mounted) return;
      setState(() {
        _directory = ClientDirectory.fromBookings(bookings);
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
    await _fetchClients();
  }

  Future<void> _openClient(ClientSummary client) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => ClientBookingsScreen(
          repository: widget.repository,
          groupKey: client.groupKey,
          initialClient: client,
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

    final directory = _directory;
    if (_error != null || directory == null) {
      final colors = context.colors;
      return CenteredMessage(
        child: EmptyState(
          icon: Icons.cloud_off_rounded,
          iconColor: colors.onErrorContainer,
          iconBackground: colors.errorContainer,
          title: "Couldn't load your clients",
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

    if (directory.isEmpty) {
      return const CenteredMessage(
        child: EmptyState(
          icon: Icons.people_outline_rounded,
          title: 'No clients yet',
          message:
              'Add a booking with a client name and phone number, and your '
              'clients will appear here.',
        ),
      );
    }

    return _ClientsContent(directory: directory, onOpenClient: _openClient);
  }
}

class _ClientsContent extends StatelessWidget {
  const _ClientsContent({required this.directory, required this.onOpenClient});

  final ClientDirectory directory;
  final ValueChanged<ClientSummary> onOpenClient;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final textStyles = context.textStyles;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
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
                      'Clients',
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
                      '${directory.totalClients}',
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
                'Clients from your bookings, grouped by phone number or by '
                'name when no phone number is saved.',
                style: textStyles.bodyMedium?.copyWith(
                  color: colors.onSurfaceVariant,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              for (
                var index = 0;
                index < directory.clients.length;
                index++
              ) ...[
                if (index > 0) const SizedBox(height: 12),
                ClientSummaryCard(
                  key: ClientsScreen.clientKey(
                    directory.clients[index].groupKey,
                  ),
                  client: directory.clients[index],
                  onTap: () => onOpenClient(directory.clients[index]),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
