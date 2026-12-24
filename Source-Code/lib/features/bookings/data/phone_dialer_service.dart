import 'package:url_launcher/url_launcher.dart';

/// Builds a `tel:` [Uri] from a client's phone number, preserving a leading `+`
/// and digits.
Uri buildDialUri(String phoneNumber) {
  final cleaned = phoneNumber.trim().replaceAll(RegExp(r'[^0-9+]'), '');
  return Uri(scheme: 'tel', path: cleaned);
}

/// Callback that opens the phone dialer for [uri].
typedef PhoneDialerLauncher = Future<bool> Function(Uri uri);

/// Opens the system phone dialer with [uri] without placing the call.
Future<bool> defaultPhoneDialerLauncher(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);
