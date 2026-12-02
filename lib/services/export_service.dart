import 'dart:convert';
import 'dart:io' show Platform, File;
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:universal_html/html.dart' as html;

class ExportService {
  /// Main export method that works on all platforms
  static Future<void> exportData({
    required BuildContext context,
    required String data,
    required String fileName,
    required String format,
  }) async {
    try {
      if (kIsWeb) {
        // Web export - direct download
        await _exportForWeb(data, fileName, format);
      } else if (Platform.isAndroid || Platform.isIOS) {
        // Mobile export using share_plus (opens system share sheet)
        await _exportForMobile(context, data, fileName, format);
      } else {
        // Desktop export (Windows, macOS, Linux)
        await _exportForDesktop(context, data, fileName, format);
      }

      // Show success message (context may be stale after the awaits above)
      if (!kIsWeb && context.mounted) {
        // For mobile/desktop, show a snackbar
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Data exported successfully as $format'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
      }

    } catch (e) {
      // Show error message
      if (!kIsWeb && context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Export failed: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 5),
          ),
        );
      } else {
        // For web, use alert dialog or console log
        debugPrint('Export failed: $e');
      }
      rethrow;
    }
  }

  /// Web-specific export implementation
  static Future<void> _exportForWeb(String data, String fileName, String format) async {
    final bytes = utf8.encode(data);
    final mimeType = format == 'csv' ? 'text/csv' : 'application/json';
    final blob = html.Blob([bytes], mimeType);
    final url = html.Url.createObjectUrlFromBlob(blob);
    final anchor = html.document.createElement('a') as html.AnchorElement
      ..href = url
      ..download = fileName
      ..style.display = 'none';

    html.document.body?.children.add(anchor);
    anchor.click();
    html.document.body?.children.remove(anchor);
    html.Url.revokeObjectUrl(url);
  }

  /// Mobile-specific export implementation (Android & iOS)
  static Future<void> _exportForMobile(
      BuildContext context,
      String data,
      String fileName,
      String format
      ) async {
    // Get temporary directory to save the file
    final directory = await getTemporaryDirectory();
    final file = File('${directory.path}/$fileName');
    await file.writeAsString(data);

    // Use share_plus to open system share sheet
    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path)],
        subject: 'Patient Data Export',
        text: 'Exported patient data in $format format',
      ),
    );

    // Clean up: delete the temporary file after a delay
    Future.delayed(const Duration(seconds: 30), () {
      if (file.existsSync()) {
        file.deleteSync();
      }
    });
  }

  /// Desktop-specific export implementation (Windows, macOS, Linux)
  static Future<void> _exportForDesktop(
      BuildContext context,
      String data,
      String fileName,
      String format
      ) async {
    // Try to get downloads directory, fallback to documents directory
    final directory = await getDownloadsDirectory() ?? await getApplicationDocumentsDirectory();
    final filePath = '${directory.path}/$fileName';
    final file = File(filePath);
    await file.writeAsString(data);

    // For desktop, show a dialog with the file path and offer to open/share
    if (!context.mounted) return;
    final shouldShare = await _showDesktopExportDialog(context, filePath, format);

    if (shouldShare) {
      // Use share_plus which works on desktop too
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          subject: 'Patient Data Export - $fileName',
        ),
      );
    }
  }

  /// Show dialog for desktop users with file location info
  static Future<bool> _showDesktopExportDialog(
      BuildContext context,
      String filePath,
      String format
      ) async {
    return await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Export Successful'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Your data has been exported as $format format.'),
              const SizedBox(height: 12),
              const Text(
                'File saved to:',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              SelectableText(
                filePath,
                style: TextStyle(fontSize: 12, color: Colors.grey[600]),
              ),
              const SizedBox(height: 16),
              const Text('Would you like to share this file?'),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('No Thanks'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Share File'),
            ),
          ],
        );
      },
    ) ?? false;
  }

  /// Universal clipboard method (works on all platforms)
  static Future<void> copyToClipboard(String data, BuildContext context) async {
    try {
      if (kIsWeb) {
        // Web clipboard API
        await html.window.navigator.clipboard?.writeText(data);
      } else {
        // Mobile/Desktop clipboard using Flutter services
        await Clipboard.setData(ClipboardData(text: data));
      }

      // Show success message (guard: clipboard write above is async)
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('📋 Data copied to clipboard'),
            backgroundColor: Colors.green,
            duration: Duration(seconds: 2),
          ),
        );
      }

    } catch (e) {
      // Show error message
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Failed to copy to clipboard: ${e.toString()}'),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 3),
          ),
        );
      }
      rethrow;
    }
  }
}