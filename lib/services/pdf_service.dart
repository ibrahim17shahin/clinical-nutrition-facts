import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import '../models/patient_model.dart';
import '../models/nutrition_result.dart';

class PdfService {
  // --- Professional Color Palette ---
  static const PdfColor _primaryColor = PdfColor.fromInt(0xFF1E3A8A);
  static const PdfColor _surfaceColor = PdfColor.fromInt(0xFFF3F4F6);
  static const PdfColor _textColor = PdfColor.fromInt(0xFF111827);
  static const PdfColor _mutedTextColor = PdfColor.fromInt(0xFF6B7280);
  static const PdfColor _borderColor = PdfColor.fromInt(0xFFE5E7EB);
  static const PdfColor _successColor = PdfColor.fromInt(0xFF10B981);
  static const PdfColor _warningColor = PdfColor.fromInt(0xFFF59E0B);
  static const PdfColor _dangerColor = PdfColor.fromInt(0xFFEF4444);

  // --- Constants ---
  static const double _defaultPadding = 40.0;
  static const double _sectionSpacing = 20.0;
  static const double _itemSpacing = 10.0;
  static final pw.Font _defaultFont = pw.Font.helvetica();
  static pw.Font? _arabicFont;
  static pw.Font? _robotoFont;
  static bool _isFontLoaded = false;
  static pw.MemoryImage? _logoImage;
  static bool _isLogoLoaded = false;

  // --- Font Helpers ---
  static pw.Font _fontFor(bool isArabic, {bool bold = false}) {
    if (isArabic && _arabicFont != null) return _arabicFont!;
    if (bold && _robotoFont != null) return _robotoFont!;
    return _defaultFont;
  }

  // --- Font Loading ---
  static Future<void> _loadFonts() async {
    if (_isFontLoaded) return;
    try {
      final arabicData = await rootBundle.load('lib/assets/fonts/NotoNaskhArabic-Regular.ttf');
      _arabicFont = pw.Font.ttf(arabicData);
      debugPrint('Arabic font loaded successfully.');
    } catch (e) {
      debugPrint('!!! CRITICAL: Arabic font load error: $e');
    }
    try {
      final robotoData = await rootBundle.load('lib/assets/fonts/Roboto-Regular.ttf');
      _robotoFont = pw.Font.ttf(robotoData);
      debugPrint('Roboto font loaded successfully.');
    } catch (e) {
      debugPrint('!!! CRITICAL: Roboto font load error: $e');
    }
    _isFontLoaded = true;
  }

  // --- Logo Loading ---
  static Future<void> _loadLogo() async {
    if (_isLogoLoaded) return;
    try {
      final logoData = await rootBundle.load('lib/assets/images/logo4.png');
      _logoImage = pw.MemoryImage(logoData.buffer.asUint8List());
      _isLogoLoaded = true;
      debugPrint('Logo loaded successfully.');
    } catch (e) {
      debugPrint('!!! CRITICAL: Logo load error. Check assets and pubspec.yaml. Error: $e');
      _isLogoLoaded = true;
    }
  }

  // --- Public API ---
  static Future<Uint8List> generatePDF({
    required PatientModel patient,
    required NutritionResult results,
    required bool isArabic,
  }) async {
    await _loadFonts();
    await _loadLogo();

    // Use Unicode-capable fonts so bullets/symbols render in both languages.
    final baseFont = (isArabic && _arabicFont != null) ? _arabicFont! : (_robotoFont ?? _defaultFont);
    final boldFont = (isArabic && _arabicFont != null) ? _arabicFont! : (_robotoFont ?? pw.Font.helveticaBold());
    final fallback = <pw.Font>[
      if (_robotoFont != null) _robotoFont!,
      if (_arabicFont != null) _arabicFont!,
    ];

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: baseFont,
        bold: boldFont,
        fontFallback: fallback,
      ),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(_defaultPadding),
        textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        header: (context) => _buildHeader(context, patient, isArabic),
        footer: (context) => _buildFooter(context, isArabic),
        build: (context) => [
          _buildPatientInfoSection(patient, isArabic),
          pw.SizedBox(height: _sectionSpacing),
          _buildKeyMetricsSection(results, patient.gender, isArabic),
          pw.SizedBox(height: _sectionSpacing),
          _buildDetailedAnalysisSection(results, isArabic),
          pw.SizedBox(height: _sectionSpacing),
          _buildRecommendationsSection(isArabic),
          pw.SizedBox(height: _sectionSpacing),
          _buildMacronutrientChart(results, isArabic),
        ],
      ),
    );

    return pdf.save();
  }

  static Future<void> generateAndPrintPDF({
    required PatientModel patient,
    required NutritionResult results,
    required bool isArabic,
  }) async {
    try {
      final pdfBytes = await generatePDF(
        patient: patient,
        results: results,
        isArabic: isArabic,
      );
      await Printing.layoutPdf(
        onLayout: (_) => Future.value(pdfBytes),
        name: 'Nutrition Report',
      );
    } catch (e) {
      debugPrint('Error printing PDF: $e');
      rethrow;
    }
  }

  // --- UI Builder Methods ---

  static pw.Widget _buildHeader(pw.Context context, PatientModel patient, bool isArabic) {
    final localizations = _PdfLocalizations(isArabic);

    return pw.Container(
      padding: const pw.EdgeInsets.only(bottom: 10),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          // Logo and company info
          pw.Row(
            children: [
              if (_logoImage != null)
                pw.Container(
                  width: 50,
                  height: 50,
                  child: pw.Image(_logoImage!),
                ),
              pw.SizedBox(width: 10),
              pw.Column(
                crossAxisAlignment: isArabic ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(
                    localizations.companyName,
                    style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold, color: _primaryColor, font: _fontFor(isArabic, bold: true)),
                  ),
                  pw.Text(localizations.reportTitle, style: pw.TextStyle(fontSize: 14, color: _mutedTextColor, font: _fontFor(isArabic))),
                ],
              ),
            ],
          ),
          // Patient info
          pw.Column(
            crossAxisAlignment: isArabic ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
            children: [
              pw.Text(
                patient.name,
                style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: _textColor, font: _fontFor(isArabic, bold: true)),
              ),
              pw.Text(
                DateFormat('d MMMM yyyy').format(DateTime.now()),
                style: pw.TextStyle(fontSize: 12, color: _mutedTextColor, font: _fontFor(isArabic)),
              ),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _buildFooter(pw.Context context, bool isArabic) {
    final localizations = _PdfLocalizations(isArabic);
    return pw.Container(
      padding: const pw.EdgeInsets.only(top: 10),
      decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(color: _borderColor, width: 1))),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(localizations.developerInfo, style: pw.TextStyle(fontSize: 10, color: _mutedTextColor, font: _fontFor(isArabic))),
          pw.Text('${localizations.pageOf} ${context.pageNumber} of ${context.pagesCount}', style: pw.TextStyle(fontSize: 10, color: _mutedTextColor, font: _fontFor(isArabic))),
          pw.Text(localizations.contact, style: pw.TextStyle(fontSize: 10, color: _mutedTextColor, font: _fontFor(isArabic))),
        ],
      ),
    );
  }

  static pw.Widget _buildSectionTitle(String title, bool isArabic) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(bottom: _itemSpacing),
      child: pw.Text(
        title,
        style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold, color: _primaryColor, font: _fontFor(isArabic, bold: true)),
      ),
    );
  }

  static pw.Widget _buildPatientInfoSection(PatientModel patient, bool isArabic) {
    final localizations = _PdfLocalizations(isArabic);
    final gender = localizations.getGenderText(patient.gender);
    final info = [
      PatientInfoRow(localizations.ageText, '${patient.age} ${localizations.years}'),
      PatientInfoRow(localizations.genderText, gender),
      PatientInfoRow(localizations.heightText, '${patient.height} ${localizations.cm}'),
      PatientInfoRow(localizations.weightText, '${patient.weight} ${localizations.kg}'),
    ];

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(localizations.patientInfoText, isArabic),
        pw.Container(
          padding: const pw.EdgeInsets.all(_itemSpacing),
          decoration: pw.BoxDecoration(color: _surfaceColor, borderRadius: pw.BorderRadius.circular(8)),
          child: pw.Column(
            children: info.map((item) {
              return pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 4),
                child: pw.Directionality(
                  textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
                  child: pw.Row(
                    children: [
                      pw.Expanded(
                        flex: 2,
                        child: pw.Text(item.label, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: _textColor, font: _fontFor(isArabic, bold: true))),
                      ),
                      pw.Expanded(
                        flex: 3,
                        child: pw.Text(item.value, style: pw.TextStyle(color: _mutedTextColor, font: _fontFor(isArabic))),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
        if (patient.comments.isNotEmpty) ...[
          pw.SizedBox(height: _itemSpacing),
          pw.Text(localizations.commentsText, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: _textColor, font: _fontFor(isArabic, bold: true))),
          pw.Directionality(
            textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
            child: pw.Container(
              width: double.infinity,
              child: pw.Text(
                patient.comments,
                style: pw.TextStyle(color: _mutedTextColor, font: _fontFor(isArabic)),
              ),
            ),
          ),
        ],
      ],
    );
  }

  static pw.Widget _buildKeyMetricsSection(NutritionResult results, String gender, bool isArabic) {
    final localizations = _PdfLocalizations(isArabic);
    final metrics = [
      MetricData(localizations.bmiTitle, results.bmi.toStringAsFixed(1), _getBmiStatus(results.bmi)),
      MetricData(localizations.bodyFatTitle, '${results.fatPercentage.toStringAsFixed(1)}%', _getBodyFatStatus(results.fatPercentage, gender)),
      MetricData(localizations.energyNeedsTitle, '${results.totalDailyRequirements.toStringAsFixed(0)} ${localizations.kcal}', 'normal'),
      MetricData(localizations.idealWeightTitle, '${results.idealBodyWeight.toStringAsFixed(1)} ${localizations.kg}', 'normal'),
    ];

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(localizations.keyMetricsText, isArabic),
        pw.Directionality(
          textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
          child: pw.Wrap(
            spacing: _itemSpacing,
            runSpacing: _itemSpacing,
            children: metrics.map((m) {
              final statusColor = _getStatusColor(m.status);
              return pw.Expanded(
                flex: 1,
                child: pw.Container(
                  padding: const pw.EdgeInsets.all(_itemSpacing),
                  decoration: pw.BoxDecoration(
                    color: _surfaceColor,
                    borderRadius: pw.BorderRadius.circular(8),
                    border: pw.Border.all(color: statusColor, width: 1.5),
                  ),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.center,
                    children: [
                      pw.Text(
                        m.title,
                        style: pw.TextStyle(fontSize: 12, color: _mutedTextColor, font: _fontFor(isArabic)),
                      ),
                      pw.SizedBox(height: 5),
                      pw.Text(m.value, style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: statusColor, font: _fontFor(isArabic, bold: true))),
                      pw.SizedBox(height: 5),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: pw.BoxDecoration(color: statusColor, borderRadius: pw.BorderRadius.circular(10)),
                        child: pw.Text(
                          localizations.getStatusText(m.status),
                          style: pw.TextStyle(fontSize: 8, color: PdfColors.white, fontWeight: pw.FontWeight.bold, font: _fontFor(isArabic, bold: true)),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // NEW: Detailed Analysis Section
  static pw.Widget _buildDetailedAnalysisSection(NutritionResult results, bool isArabic) {
    final localizations = _PdfLocalizations(isArabic);
    final analysisData = [
      [localizations.leanMassText, '${results.leanBodyMass.toStringAsFixed(2)} ${localizations.kg}'],
      [localizations.fatMassText, '${results.fatMass.toStringAsFixed(2)} ${localizations.kg} (${results.fatPercentage.toStringAsFixed(2)}%)'],
      [localizations.boneMassText, '${results.boneMass.toStringAsFixed(2)} ${localizations.kg}'],
      [localizations.totalBodyWaterText, '${results.totalBodyWater.toStringAsFixed(2)} ${localizations.liters}'],
      [localizations.bmrText, '${results.basalEnergyExpenditure.toStringAsFixed(2)} ${localizations.kcal}'],
      [localizations.fluidNeedsText, '${results.fluidNeeds.toStringAsFixed(0)} ${localizations.liters}'],
      [localizations.proteinNeedsText, '${results.proteinNeeds.toStringAsFixed(1)} ${localizations.grams}'],
      [localizations.fatNeedsText, '${results.fatNeeds.toStringAsFixed(1)} ${localizations.grams}'],
      [localizations.carbNeedsText, '${results.carbNeeds.toStringAsFixed(1)} ${localizations.grams}'],
    ];

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(localizations.detailedAnalysisText, isArabic),
        pw.Directionality(
          textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
          child: pw.Container(
            decoration: pw.BoxDecoration(color: _surfaceColor, borderRadius: pw.BorderRadius.circular(8)),
            child: pw.TableHelper.fromTextArray(
              context: null,
              data: analysisData,
              border: pw.TableBorder.all(color: _borderColor, width: 0.5),
              headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: _textColor, font: _fontFor(isArabic, bold: true)),
              cellStyle: pw.TextStyle(color: _mutedTextColor, font: _fontFor(isArabic)),
              cellAlignments: {
                0: isArabic ? pw.Alignment.centerRight : pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
              },
              columnWidths: {
                0: const pw.FlexColumnWidth(),
                1: const pw.FlexColumnWidth(),
              },
              cellPadding: const pw.EdgeInsets.all(8),
            ),
          ),
        ),
      ],
    );
  }

  // NEW: Recommendations Section
  static pw.Widget _buildRecommendationsSection(bool isArabic) {
    final localizations = _PdfLocalizations(isArabic);
    final dontList = localizations.dontList;
    final doList = localizations.doList;

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(localizations.recommendationsText, isArabic),
        pw.Container(
          padding: const pw.EdgeInsets.all(_itemSpacing),
          decoration: pw.BoxDecoration(color: _surfaceColor, borderRadius: pw.BorderRadius.circular(8)),
          child: pw.Directionality(
            textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // "Don't" Column
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: isArabic ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        localizations.dontText,
                        style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: _dangerColor, font: _fontFor(isArabic, bold: true)),
                      ),
                      pw.SizedBox(height: _itemSpacing / 2),
                      ...dontList.map((text) => pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 4),
                        child: pw.Row(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              '•',
                              style: pw.TextStyle(fontSize: 12, color: _dangerColor, font: _fontFor(isArabic)),
                            ),
                            pw.SizedBox(width: 5),
                            pw.Expanded(
                              child: pw.Text(
                                text,
                                style: pw.TextStyle(fontSize: 10, color: _textColor, font: _fontFor(isArabic)),
                              ),
                            ),
                          ],
                        ),
                      )),
                    ],
                  ),
                ),
                pw.SizedBox(width: _itemSpacing),
                // "Do" Column
                pw.Expanded(
                  child: pw.Column(
                    crossAxisAlignment: isArabic ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        localizations.doText,
                        style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: _successColor, font: _fontFor(isArabic, bold: true)),
                      ),
                      pw.SizedBox(height: _itemSpacing / 2),
                      ...doList.map((text) => pw.Padding(
                        padding: const pw.EdgeInsets.only(bottom: 4),
                        child: pw.Row(
                          crossAxisAlignment: pw.CrossAxisAlignment.start,
                          children: [
                            pw.Text(
                              '•',
                              style: pw.TextStyle(fontSize: 12, color: _successColor, font: _fontFor(isArabic)),
                            ),
                            pw.SizedBox(width: 5),
                            pw.Expanded(
                              child: pw.Text(
                                text,
                                style: pw.TextStyle(fontSize: 10, color: _textColor, font: _fontFor(isArabic)),
                              ),
                            ),
                          ],
                        ),
                      )),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildMacronutrientChart(NutritionResult results, bool isArabic) {
    final localizations = _PdfLocalizations(isArabic);
    final totalCalories = results.totalDailyRequirements <= 0 ? 1 : results.totalDailyRequirements;
    final proteinPercent = (results.proteinCalories / totalCalories * 100).clamp(0.0, 100.0);
    final fatPercent = (results.fatCalories / totalCalories * 100).clamp(0.0, 100.0);
    final carbPercent = (results.carbCalories / totalCalories * 100).clamp(0.0, 100.0);

    final macroData = [
      MacroData(localizations.proteinText, proteinPercent, PdfColors.blue),
      MacroData(localizations.fatText, fatPercent, PdfColors.green),
      MacroData(localizations.carbsText, carbPercent, PdfColors.orange),
    ];

    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _buildSectionTitle(localizations.macronutrientDistributionTitle, isArabic),
        pw.Container(
          padding: const pw.EdgeInsets.all(_itemSpacing),
          decoration: pw.BoxDecoration(color: _surfaceColor, borderRadius: pw.BorderRadius.circular(8)),
          child: pw.Directionality(
            textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
            child: pw.Column(
              children: [
                // Bar Chart
                pw.Container(
                  height: 150,
                  child: pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: macroData.map((macro) {
                      return pw.Expanded(
                        child: pw.Column(
                          mainAxisAlignment: pw.MainAxisAlignment.end,
                          crossAxisAlignment: pw.CrossAxisAlignment.center,
                          children: [
                            pw.Container(
                              width: double.infinity,
                              height: 15,
                              margin: const pw.EdgeInsets.symmetric(horizontal: 4),
                              decoration: pw.BoxDecoration(
                                color: _borderColor,
                                borderRadius: pw.BorderRadius.circular(4),
                              ),
                              child: pw.Row(
                                children: [
                                  pw.Expanded(
                                    flex: macro.percent.round(),
                                    child: pw.Container(
                                      decoration: pw.BoxDecoration(
                                        color: macro.color,
                                        borderRadius: pw.BorderRadius.circular(4),
                                      ),
                                    ),
                                  ),
                                  pw.Expanded(
                                    flex: (100 - macro.percent).round(),
                                    child: pw.SizedBox.shrink(),
                                  ),
                                ],
                              ),
                            ),
                            pw.SizedBox(height: 5),
                            pw.Text(
                              '${macro.percent.toStringAsFixed(1)}%',
                              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: _textColor, font: _fontFor(isArabic, bold: true)),
                            ),
                            pw.Text(
                              macro.name,
                              style: pw.TextStyle(fontSize: 10, color: _mutedTextColor, font: _fontFor(isArabic)),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
                pw.SizedBox(height: _itemSpacing),
                // Gram Values below the chart
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
                  children: [
                    _buildMacroLegend(localizations.proteinText, '${results.proteinNeeds.toStringAsFixed(0)} ${localizations.grams}', PdfColors.blue, isArabic),
                    _buildMacroLegend(localizations.fatText, '${results.fatNeeds.toStringAsFixed(0)} ${localizations.grams}', PdfColors.green, isArabic),
                    _buildMacroLegend(localizations.carbsText, '${results.carbNeeds.toStringAsFixed(0)} ${localizations.grams}', PdfColors.orange, isArabic),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static pw.Widget _buildMacroLegend(String name, String value, PdfColor color, bool isArabic) {
    return pw.Row(
      mainAxisSize: pw.MainAxisSize.min,
      children: [
        pw.Container(
          width: 12,
          height: 12,
          decoration: pw.BoxDecoration(
            color: color,
            shape: pw.BoxShape.circle,
          ),
        ),
        pw.SizedBox(width: 8),
        pw.Text(
          name,
          style: pw.TextStyle(fontSize: 10, color: _textColor, font: _fontFor(isArabic)),
        ),
        pw.SizedBox(width: 8),
        pw.Text(
          value,
          style: pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
            color: _textColor,
            font: _fontFor(isArabic, bold: true),
          ),
        ),
      ],
    );
  }

  // --- Utility Methods ---
  static String _getBmiStatus(double bmi) {
    if (bmi < 18.5) return 'low';
    if (bmi < 25) return 'normal';
    if (bmi < 30) return 'high';
    return 'very_high';
  }

  static String _getBodyFatStatus(double fatPercentage, String gender) {
    final isMale = gender.toLowerCase() == 'male';
    if (isMale) {
      if (fatPercentage < 6) return 'very_low';
      if (fatPercentage < 14) return 'excellent';
      if (fatPercentage < 18) return 'good';
      if (fatPercentage < 25) return 'acceptable';
      return 'high';
    } else {
      if (fatPercentage < 14) return 'very_low';
      if (fatPercentage < 21) return 'excellent';
      if (fatPercentage < 25) return 'good';
      if (fatPercentage < 32) return 'acceptable';
      return 'high';
    }
  }

  static PdfColor _getStatusColor(String status) {
    switch (status) {
      case 'very_low':
      case 'low':
        return _warningColor;
      case 'normal':
      case 'excellent':
      case 'good':
        return _successColor;
      case 'high':
      case 'acceptable':
        return _warningColor;
      case 'very_high':
        return _dangerColor;
      default:
        return _mutedTextColor;
    }
  }
}

// --- Data Classes for Type Safety ---
class PatientInfoRow {
  final String label;
  final String value;
  PatientInfoRow(this.label, this.value);
}

class MetricData {
  final String title;
  final String value;
  final String status;
  MetricData(this.title, this.value, this.status);
}

class MacroData {
  final String name;
  final double percent;
  final PdfColor color;
  MacroData(this.name, this.percent, this.color);
}

// HELPER CLASS FOR LOCALIZATION - MUST BE INSIDE THE SAME FILE
class _PdfLocalizations {
  final bool isArabic;
  _PdfLocalizations(this.isArabic);

  // --- General ---
  String get companyName => isArabic ? 'التحليل الغذائي ' : ' Nutrition Analysis';
  String get reportTitle => isArabic ? 'تقرير التحليل الغذائي' : 'Nutrition Analysis Report';
  String get generatedOn => isArabic ? 'تم إنشاؤه في' : 'Generated on';
  String get pageOf => isArabic ? 'صفحة' : 'Page';
  String get developerInfo => isArabic ? '' : '';
  String get contact => isArabic ? '' : '';

  // --- Section Titles ---
  String get patientInfoText => isArabic ? 'معلومات المريض' : 'Patient Information';
  String get keyMetricsText => isArabic ? 'المؤشرات الرئيسية' : 'Key Metrics';
  String get detailedAnalysisText => isArabic ? 'التحليل المفصل' : 'Detailed Analysis';
  String get recommendationsText => isArabic ? 'التوصيات الغذائية' : 'Nutritional Recommendations';
  String get bodyCompositionTitle => isArabic ? 'تكوين الجسم' : 'Body Composition';
  String get macronutrientDistributionTitle => isArabic ? 'توزيع المغذيات الكبرى' : 'Macronutrient Distribution';

  // --- Patient Info ---
  String get ageText => isArabic ? 'العمر' : 'Age';
  String get genderText => isArabic ? 'الجنس' : 'Gender';
  String get heightText => isArabic ? 'الطول' : 'Height';
  String get weightText => isArabic ? 'الوزن' : 'Weight';
  String get commentsText => isArabic ? 'ملاحظات' : 'Comments';
  String get years => isArabic ? 'سنة' : 'years';
  String get cm => isArabic ? 'سم' : 'cm';
  String get kg => isArabic ? 'كجم' : 'kg';

  // --- Key Metrics ---
  String get bmiTitle => isArabic ? 'مؤشر كتلة الجسم' : 'BMI';
  String get bodyFatTitle => isArabic ? 'نسبة الدهون' : 'Body Fat';
  String get energyNeedsTitle => isArabic ? 'احتياج الطاقة' : 'Energy Needs';
  String get idealWeightTitle => isArabic ? 'الوزن المثالي' : 'Ideal Weight';
  String get kcal => isArabic ? 'سعر حراري' : 'kcal';

  // --- Detailed Analysis ---
  String get leanMassText => isArabic ? 'الكتلة العضلية' : 'Lean Body Mass';
  String get fatMassText => isArabic ? 'الكتلة الدهنية' : 'Fat Mass';
  String get boneMassText => isArabic ? 'كتلة العظام' : 'Bone Mass';
  String get totalBodyWaterText => isArabic ? 'مجموع الماء في الجسم' : 'Total Body Water';
  String get bmrText => isArabic ? 'معدل الأيض الأساسي' : 'Basal Metabolic Rate (BMR)';
  String get fluidNeedsText => isArabic ? 'احتياجات السوائل' : 'Fluid Needs';
  String get proteinNeedsText => isArabic ? 'احتياجات البروتين' : 'Protein Needs';
  String get fatNeedsText => isArabic ? 'احتياجات الدهون' : 'Fat Needs';
  String get carbNeedsText => isArabic ? 'احتياجات الكربوهيدرات' : 'Carb Needs';
  String get liters => isArabic ? 'لتر' : 'Liters';
  String get grams => isArabic ? 'جرام' : 'grams';

  // --- Recommendations ---
  String get dontText => isArabic ? 'لا تفعل' : "Don't";
  String get doText => isArabic ? 'افعل' : 'Do';

  // Advice Items - "Don't"
  List<String> get dontList => isArabic ? [
    'لا يوجد تلوث أثناء الأكل - ووقت التلوث أقل من وقت التمرين',
    'لا يوجد سكر - فقط ما يوجد بشكل طبيعي في الفاكهة',
    'لا وجبات خفيفة - باستثناء الخضروات والفواكه',
    'لا تتناول الطعام في المطاعم - إلا إذا كانت الوجبة مناسبة للبرنامج',
  ] : [
    'No TV while eating - TV time is less than exercise time',
    'No sugar - only what is naturally in fruit',
    'No snacks - except for vegetables and fruits',
    'Do not eat in restaurants - unless the meal is suitable for the program',
  ];

  // Advice Items - "Do"
  List<String> get doList => isArabic ? [
    'تناول وجبة فطور صحية - ولكن ليس أكثر من اللازم',
    'أكثر من تناول الخضروات والفواكه يوميًا',
    'تناول الدهون الصحية - زيت الزيتون والزيوت النباتية والمكسرات',
    'تحرك أكثر! المشي أو ممارسة الرياضة لمدة 60 دقيقة أو أكثر كل يوم',
    'تناول طعامًا حقيقيًا - معظمه طازج وصحي مثلج أو معلب',
    'اللحوم المعتدلة ومنتجات الألبان قليلة الدسم',
    'إذا كنت تأكل 1000 سعر حراري أقل كل يوم مما تتناوله عادة وتحافظ على مستوى نشاطك كما هو ، فسوف تفقد حوالي كيلو واحد في الأسبوع',
  ] : [
    'Eat a healthy breakfast - but not more than necessary',
    'Eat more vegetables and fruits daily',
    'Eat healthy fats - olive oil, vegetable oils, and nuts',
    'Move more! Walk or exercise for 60 minutes or more every day',
    'Eat real food - mostly fresh, healthy, frozen or canned',
    'Moderate meat and low-fat dairy products',
    'If you eat 1000 calories less per day than usual and maintain your activity level as it is, you will lose about one kilo per week',
  ];

  // --- Macronutrients ---
  String get proteinText => isArabic ? 'البروتين' : 'Protein';
  String get fatText => isArabic ? 'الدهون' : 'Fat';
  String get carbsText => isArabic ? 'النشويات' : 'Carbs';

  // --- Status ---
  String getGenderText(String gender) => isArabic ? (gender.toLowerCase() == 'male' ? 'ذكر' : 'أنثى') : gender;
  String getStatusText(String status) {
    switch (status) {
      case 'very_low': case 'low': return isArabic ? 'منخفض' : 'Low';
      case 'normal': return isArabic ? 'طبيعي' : 'Normal';
      case 'excellent': return isArabic ? 'ممتاز' : 'Excellent';
      case 'good': return isArabic ? 'جيد' : 'Good';
      case 'acceptable': return isArabic ? 'مقبول' : 'Acceptable';
      case 'high': case 'very_high': return isArabic ? 'مرتفع' : 'High';
      default: return isArabic ? 'غير معروف' : 'Unknown';
    }
  }
}
