import 'dart:convert';
import 'dart:typed_data';

import 'package:share_plus/share_plus.dart';

/// Abstraction for saving or sharing an exported CSV file.
abstract interface class BookingExportService {
  Future<void> exportCsv({
    required String fileName,
    required String csvContent,
  });
}

/// Shares or saves the CSV file using the platform share sheet.
///
/// On Android, users can pick Files/Drive to save the CSV or share it with
/// another app.
class ShareBookingExportService implements BookingExportService {
  const ShareBookingExportService();

  @override
  Future<void> exportCsv({
    required String fileName,
    required String csvContent,
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(csvContent));
    final file = XFile.fromData(bytes, mimeType: 'text/csv', name: fileName);
    await SharePlus.instance.share(
      ShareParams(
        files: [file],
        fileNameOverrides: [fileName],
        subject: 'Notifyloop Bookings Export',
        text: 'Exported bookings CSV from Notifyloop.',
      ),
    );
  }
}
