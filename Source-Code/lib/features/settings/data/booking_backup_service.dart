import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:share_plus/share_plus.dart';

/// Abstraction for exporting and picking JSON backup files.
abstract interface class BookingBackupService {
  Future<void> exportBackup({
    required String fileName,
    required String jsonContent,
  });

  /// Returns the selected backup file contents, or `null` if cancelled.
  Future<String?> pickBackupJson();
}

/// Uses the platform share sheet to save/share backups and the system file
/// picker to select a backup JSON file for restore.
class LocalBookingBackupService implements BookingBackupService {
  const LocalBookingBackupService();

  @override
  Future<void> exportBackup({
    required String fileName,
    required String jsonContent,
  }) async {
    final bytes = Uint8List.fromList(utf8.encode(jsonContent));
    final file = XFile.fromData(
      bytes,
      mimeType: 'application/json',
      name: fileName,
    );
    await SharePlus.instance.share(
      ShareParams(
        files: [file],
        fileNameOverrides: [fileName],
        subject: 'Notifyloop Bookings Backup',
        text: 'JSON backup of Notifyloop bookings.',
      ),
    );
  }

  @override
  Future<String?> pickBackupJson() async {
    final files = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['json'],
    );
    if (files.isEmpty) return null;
    final path = files.first.path;
    if (path != null) {
      return File(path).readAsString();
    }
    return null;
  }
}
