import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/calculation_provider.dart';
import '../services/creative_pdf_service.dart';
import '../services/modern_pdf_service.dart';
import '../services/pdf_service.dart';

/// Report options dialog (design + language) and PDF generation.
///
/// Kept out of `home_screen.dart` so the main screen only wires the button.
class ReportDialog {
  ReportDialog._();

  static void show(BuildContext context) {
    final provider = Provider.of<CalculationProvider>(context, listen: false);

    if (!provider.isCalculated || provider.results == null) {
      _snack(context, 'Please calculate nutrition first!', Colors.red);
      return;
    }

    // Capture the screen context: the dialog's own context is deactivated as
    // soon as the dialog pops, so PDF generation must not use it.
    final screenContext = context;
    var design = 0; // 0 = classic, 1 = creative, 2 = modern

    showDialog(
      context: context,
      builder: (BuildContext dialogCtx) {
        return StatefulBuilder(
          builder: (context, setInner) {
            return AlertDialog(
              title: const Text('Report Options'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Design / التصميم',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  RadioListTile<int>(
                    title: const Text('Classic (original)'),
                    value: 0,
                    groupValue: design,
                    activeColor: Colors.green,
                    onChanged: (v) => setInner(() => design = v ?? 0),
                  ),
                  RadioListTile<int>(
                    title: const Text('Creative (modern)'),
                    value: 1,
                    groupValue: design,
                    activeColor: Colors.green,
                    onChanged: (v) => setInner(() => design = v ?? 1),
                  ),
                  RadioListTile<int>(
                    title: const Text('Modern (InBody style)'),
                    value: 2,
                    groupValue: design,
                    activeColor: Colors.green,
                    onChanged: (v) => setInner(() => design = v ?? 2),
                  ),
                  const Divider(),
                  const Text(
                    'Language / اللغة',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      TextButton(
                        onPressed: () async {
                          Navigator.of(dialogCtx).pop();
                          await generate(
                            screenContext,
                            isArabic: false,
                            design: design,
                          );
                        },
                        child: const Text('English'),
                      ),
                      TextButton(
                        onPressed: () async {
                          Navigator.of(dialogCtx).pop();
                          await generate(
                            screenContext,
                            isArabic: true,
                            design: design,
                          );
                        },
                        child: const Text('العربية'),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// Generate (and open) the report for the current patient.
  static Future<void> generate(
    BuildContext context, {
    required bool isArabic,
    required int design,
  }) async {
    final provider = Provider.of<CalculationProvider>(context, listen: false);
    if (provider.results == null) {
      _snack(context, 'Please calculate nutrition first!', Colors.red);
      return;
    }

    try {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return const AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 16),
                Text('Generating PDF...'),
              ],
            ),
          );
        },
      );

      if (design == 2) {
        await ModernPdfService.generateAndPrintPDF(
          patient: provider.patient,
          results: provider.results!,
          isArabic: isArabic,
        );
      } else if (design == 1) {
        await CreativePdfService.generateAndPrintPDF(
          patient: provider.patient,
          results: provider.results!,
          isArabic: isArabic,
        );
      } else {
        await PdfService.generateAndPrintPDF(
          patient: provider.patient,
          results: provider.results!,
          isArabic: isArabic,
        );
      }
      if (!context.mounted) return;
      Navigator.of(context).maybePop();
      _snack(context, 'PDF generated successfully!', Colors.green);
    } catch (e) {
      if (!context.mounted) return;
      Navigator.of(context).maybePop();
      _snack(context, 'Failed to generate PDF: $e', Colors.red);
    }
  }

  static void _snack(BuildContext context, String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}
