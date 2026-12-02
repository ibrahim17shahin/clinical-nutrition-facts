import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import 'package:flutter/services.dart';
import '../models/patient_model.dart';
import '../models/nutrition_result.dart';

/// Creative, modern report design.
/// The original report remains available via [PdfService]; this is an
/// alternative "magazine style" layout with a colored hero band, circular
/// score badges and a donut-style macronutrient chart.
class CreativePdfService {
  // --- Vibrant palette ---
  static const PdfColor _ink = PdfColor.fromInt(0xFF0F172A);
  static const PdfColor _subInk = PdfColor.fromInt(0xFF475569);
  static const PdfColor _cardBg = PdfColor.fromInt(0xFFF8FAFC);
  static const PdfColor _line = PdfColor.fromInt(0xFFE2E8F0);
  static const PdfColor _violet = PdfColor.fromInt(0xFF7C3AED);
  static const PdfColor _pink = PdfColor.fromInt(0xFFEC4899);
  static const PdfColor _cyan = PdfColor.fromInt(0xFF06B6D4);
  static const PdfColor _amber = PdfColor.fromInt(0xFFF59E0B);
  static const PdfColor _green = PdfColor.fromInt(0xFF10B981);
  static const PdfColor _red = PdfColor.fromInt(0xFFEF4444);

  static final pw.Font _base = pw.Font.helvetica();
  static pw.Font? _roboto;
  static pw.Font? _arabic;
  static bool _fontsLoaded = false;
  static pw.MemoryImage? _logo;
  static bool _logoLoaded = false;

  // --- Font Helpers ---
  static pw.Font _fontFor(bool isArabic, {bool bold = false}) {
    if (isArabic && _arabic != null) return _arabic!;
    if (bold && _roboto != null) return _roboto!;
    return _base;
  }

  static Future<void> _loadAssets() async {
    if (!_fontsLoaded) {
      try {
        final r = await rootBundle.load('lib/assets/fonts/Roboto-Regular.ttf');
        _roboto = pw.Font.ttf(r);
      } catch (e) {
        debugPrint('CreativePdf: Roboto load error: $e');
      }
      try {
        final a = await rootBundle.load('lib/assets/fonts/NotoNaskhArabic-Regular.ttf');
        _arabic = pw.Font.ttf(a);
      } catch (e) {
        debugPrint('CreativePdf: Arabic font load error: $e');
      }
      _fontsLoaded = true;
    }
    if (!_logoLoaded) {
      try {
        final l = await rootBundle.load('lib/assets/images/logo4.png');
        _logo = pw.MemoryImage(l.buffer.asUint8List());
      } catch (e) {
        debugPrint('CreativePdf: logo load error: $e');
      }
      _logoLoaded = true;
    }
  }

  static Future<Uint8List> generatePDF({
    required PatientModel patient,
    required NutritionResult results,
    required bool isArabic,
  }) async {
    await _loadAssets();

    final baseFont = (isArabic && _arabic != null) ? _arabic! : (_roboto ?? _base);
    final boldFont = (isArabic && _arabic != null) ? _arabic! : (_roboto ?? pw.Font.helveticaBold());
    final fallback = <pw.Font>[
      if (_roboto != null) _roboto!,
      if (_arabic != null) _arabic!,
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
        margin: pw.EdgeInsets.zero,
        textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        build: (context) => [
          _heroBand(patient, isArabic),
          pw.SizedBox(height: 18),
          pw.Padding(
            padding: const pw.EdgeInsets.symmetric(horizontal: 36),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                _scoreRow(results, patient.gender, isArabic),
                pw.SizedBox(height: 16),
                _donutChart(results, isArabic),
                pw.SizedBox(height: 16),
                _detailGrid(results, isArabic),
                pw.SizedBox(height: 16),
                _adviceSection(isArabic),
              ],
            ),
          ),
          pw.SizedBox(height: 24),
          _footer(isArabic),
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
      final bytes = await generatePDF(
        patient: patient,
        results: results,
        isArabic: isArabic,
      );
      await Printing.layoutPdf(
        onLayout: (_) => Future.value(bytes),
        name: 'Nutrition Report (Creative)',
      );
    } catch (e) {
      debugPrint('CreativePdf print error: $e');
      rethrow;
    }
  }

  // --- Hero band with gradient + logo ---
  static pw.Widget _heroBand(PatientModel patient, bool isArabic) {
    final t = _CreativeL10n(isArabic);
    return pw.Container(
      width: double.infinity,
      padding: const pw.EdgeInsets.fromLTRB(36, 30, 36, 26),
      decoration: const pw.BoxDecoration(
        gradient: pw.LinearGradient(
          colors: [PdfColor.fromInt(0xFF7C3AED), PdfColor.fromInt(0xFFEC4899)],
          begin: pw.Alignment.topLeft,
          end: pw.Alignment.bottomRight,
        ),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          pw.Row(
            children: [
              if (_logo != null)
                pw.Container(
                  width: 54,
                  height: 54,
                  decoration: pw.BoxDecoration(
                    color: PdfColors.white,
                    borderRadius: pw.BorderRadius.circular(12),
                  ),
                  padding: const pw.EdgeInsets.all(6),
                  child: pw.Image(_logo!),
                ),
              pw.SizedBox(width: 12),
              pw.Column(
                crossAxisAlignment: isArabic ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
                children: [
                  pw.Text(t.company,
                      style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold, color: PdfColors.white, font: _fontFor(isArabic, bold: true))),
                  pw.Text(t.reportTitle,
                      style: pw.TextStyle(fontSize: 13, color: PdfColor.fromInt(0xFFF1F5F9), font: _fontFor(isArabic))),
                ],
              ),
            ],
          ),
          pw.Column(
            crossAxisAlignment: isArabic ? pw.CrossAxisAlignment.end : pw.CrossAxisAlignment.start,
            children: [
              pw.Text(patient.name,
                  style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: PdfColors.white, font: _fontFor(isArabic, bold: true))),
              pw.Text(DateFormat('d MMMM yyyy').format(DateTime.now()),
                  style: pw.TextStyle(fontSize: 11, color: PdfColor.fromInt(0xFFF1F5F9), font: _fontFor(isArabic))),
            ],
          ),
        ],
      ),
    );
  }

  // --- Circular score badges row ---
  static pw.Widget _scoreRow(NutritionResult results, String gender, bool isArabic) {
    final t = _CreativeL10n(isArabic);
    final items = <_ScoreBadge>[
      _ScoreBadge(t.bmi, results.bmi.toStringAsFixed(1), _statusColor(_bmiStatus(results.bmi))),
      _ScoreBadge(t.bodyFat, '${results.fatPercentage.toStringAsFixed(1)}%', _statusColor(_fatStatus(results.fatPercentage, gender))),
      _ScoreBadge(t.energy, results.totalDailyRequirements.toStringAsFixed(0), _violet),
      _ScoreBadge(t.idealWeight, results.idealBodyWeight.toStringAsFixed(1), _cyan),
    ];

    return pw.Wrap(
      spacing: 12,
      runSpacing: 12,
      children: items.map((b) => pw.Container(
        width: 80,
        padding: const pw.EdgeInsets.symmetric(vertical: 12, horizontal: 6),
        decoration: pw.BoxDecoration(
          color: _cardBg,
          borderRadius: pw.BorderRadius.circular(16),
          border: pw.Border.all(color: b.color, width: 2),
        ),
        child: pw.Column(
          children: [
            pw.Container(
              width: 40,
              height: 40,
              decoration: pw.BoxDecoration(color: b.color, shape: pw.BoxShape.circle),
              alignment: pw.Alignment.center,
              child: pw.Text(b.value,
                  style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: PdfColors.white, font: _fontFor(isArabic, bold: true))),
            ),
            pw.SizedBox(height: 8),
            pw.Text(b.label,
                textAlign: pw.TextAlign.center,
                style: pw.TextStyle(fontSize: 9, color: _subInk, font: _fontFor(isArabic))),
          ],
        ),
      )).toList(),
    );
  }

  // --- Donut-style macronutrient chart ---
  static pw.Widget _donutChart(NutritionResult results, bool isArabic) {
    final t = _CreativeL10n(isArabic);
    final total = results.totalDailyRequirements <= 0 ? 1 : results.totalDailyRequirements;
    final p = (results.proteinCalories / total * 100).clamp(0.0, 100.0);
    final f = (results.fatCalories / total * 100).clamp(0.0, 100.0);
    final c = (results.carbCalories / total * 100).clamp(0.0, 100.0);

    final segs = <_DonutSeg>[
      _DonutSeg(p, _pink, t.protein, '${results.proteinNeeds.toStringAsFixed(0)} ${t.grams}'),
      _DonutSeg(f, _amber, t.fat, '${results.fatNeeds.toStringAsFixed(0)} ${t.grams}'),
      _DonutSeg(c, _cyan, t.carbs, '${results.carbNeeds.toStringAsFixed(0)} ${t.grams}'),
    ];

    return pw.Container(
      padding: const pw.EdgeInsets.all(16),
      decoration: pw.BoxDecoration(
        color: _cardBg,
        borderRadius: pw.BorderRadius.circular(16),
        border: pw.Border.all(color: _line),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(t.macroTitle,
              style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold, color: _ink, font: _fontFor(isArabic, bold: true))),
          pw.SizedBox(height: 12),
          pw.Stack(
            alignment: pw.Alignment.center,
            children: [
              // stacked proportional bar
              pw.Container(
                height: 26,
                child: pw.Row(
                  children: segs.map((s) => pw.Expanded(
                    flex: s.percent.round() == 0 ? 1 : s.percent.round(),
                    child: pw.Container(color: s.color),
                  )).toList(),
                ),
              ),
              pw.Column(
                children: [
                  pw.Text(total.toStringAsFixed(0),
                      style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold, color: _ink, font: _fontFor(isArabic, bold: true))),
                  pw.Text(t.kcal, style: pw.TextStyle(fontSize: 9, color: _subInk, font: _fontFor(isArabic))),
                ],
              ),
            ],
          ),
          pw.SizedBox(height: 12),
          pw.Wrap(
            spacing: 18,
            runSpacing: 8,
            children: segs.map((s) => pw.Row(
              mainAxisSize: pw.MainAxisSize.min,
              children: [
                pw.Container(width: 12, height: 12,
                    decoration: pw.BoxDecoration(color: s.color, shape: pw.BoxShape.circle)),
                pw.SizedBox(width: 6),
                pw.Text('${s.label} ${s.percent.toStringAsFixed(0)}% · ${s.detail}',
                    style: pw.TextStyle(fontSize: 10, color: _subInk, font: _fontFor(isArabic))),
              ],
            )).toList(),
          ),
        ],
      ),
    );
  }

  // --- Two-column detail grid ---
  static pw.Widget _detailGrid(NutritionResult results, bool isArabic) {
    final t = _CreativeL10n(isArabic);
    final rows = <List<String>>[
      [t.leanMass, '${results.leanBodyMass.toStringAsFixed(2)} ${t.kg}'],
      [t.fatMass, '${results.fatMass.toStringAsFixed(2)} ${t.kg}'],
      [t.boneMass, '${results.boneMass.toStringAsFixed(2)} ${t.kg}'],
      [t.water, '${results.totalBodyWater.toStringAsFixed(2)} ${t.liters}'],
      [t.bmr, '${results.basalEnergyExpenditure.toStringAsFixed(0)} ${t.kcal}'],
      [t.fluid, '${results.fluidNeeds.toStringAsFixed(0)} ${t.liters}'],
    ];

    return pw.Wrap(
      spacing: 12,
      runSpacing: 12,
      children: rows.map((r) => pw.Container(
        width: 172,
        padding: const pw.EdgeInsets.all(12),
        decoration: pw.BoxDecoration(
          color: PdfColors.white,
          borderRadius: pw.BorderRadius.circular(12),
          border: pw.Border.all(color: _line),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(r[0], style: pw.TextStyle(fontSize: 10, color: _subInk, font: _fontFor(isArabic))),
            pw.SizedBox(height: 4),
            pw.Text(r[1],
                style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold, color: _violet, font: _fontFor(isArabic, bold: true))),
          ],
        ),
      )).toList(),
    );
  }

  // --- Do / Don't advice columns ---
  static pw.Widget _adviceSection(bool isArabic) {
    final t = _CreativeL10n(isArabic);
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Text(t.adviceTitle,
            style: pw.TextStyle(fontSize: 15, fontWeight: pw.FontWeight.bold, color: _ink, font: _fontFor(isArabic, bold: true))),
        pw.SizedBox(height: 10),
        pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Expanded(child: _adviceCard(t.dontLabel, t.dontList, _red, isArabic)),
            pw.SizedBox(width: 12),
            pw.Expanded(child: _adviceCard(t.doLabel, t.doList, _green, isArabic)),
          ],
        ),
      ],
    );
  }

  static pw.Widget _adviceCard(String title, List<String> items, PdfColor color, bool isArabic) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        color: _cardBg,
        borderRadius: pw.BorderRadius.circular(12),
        border: pw.Border.all(color: color, width: 1.5),
      ),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(title,
              style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold, color: color, font: _fontFor(isArabic, bold: true))),
          pw.SizedBox(height: 6),
          ...items.map((it) => pw.Padding(
            padding: const pw.EdgeInsets.only(bottom: 4),
            child: pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text('•', style: pw.TextStyle(fontSize: 11, color: color, font: _fontFor(isArabic))),
                pw.SizedBox(width: 5),
                pw.Expanded(
                  child: pw.Text(it, style: pw.TextStyle(fontSize: 9, color: _ink, font: _fontFor(isArabic))),
                ),
              ],
            ),
          )),
        ],
      ),
    );
  }

  static pw.Widget _footer(bool isArabic) {
    final t = _CreativeL10n(isArabic);
    return pw.Container(
      padding: const pw.EdgeInsets.fromLTRB(36, 10, 36, 14),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _line, width: 1)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(t.developer, style: pw.TextStyle(fontSize: 9, color: _subInk, font: _fontFor(isArabic))),
          pw.Text(t.contact, style: pw.TextStyle(fontSize: 9, color: _subInk, font: _fontFor(isArabic))),
        ],
      ),
    );
  }

  // --- status helpers ---
  static String _bmiStatus(double bmi) {
    if (bmi < 18.5) return 'low';
    if (bmi < 25) return 'normal';
    if (bmi < 30) return 'high';
    return 'very_high';
  }

  static String _fatStatus(double p, String gender) {
    final male = gender.toLowerCase() == 'male';
    if (male) {
      if (p < 6) return 'very_low';
      if (p < 14) return 'excellent';
      if (p < 18) return 'good';
      if (p < 25) return 'acceptable';
      return 'high';
    }
    if (p < 14) return 'very_low';
    if (p < 21) return 'excellent';
    if (p < 25) return 'good';
    if (p < 32) return 'acceptable';
    return 'high';
  }

  static PdfColor _statusColor(String s) {
    switch (s) {
      case 'normal':
      case 'excellent':
      case 'good':
        return _green;
      case 'low':
      case 'very_low':
      case 'acceptable':
      case 'high':
        return _amber;
      case 'very_high':
        return _red;
      default:
        return _subInk;
    }
  }
}

// --- Donut chart painter ---
class _DonutSeg {
  final double percent;
  final PdfColor color;
  final String label;
  final String detail;
  _DonutSeg(this.percent, this.color, this.label, this.detail);
}


class _ScoreBadge {
  final String label;
  final String value;
  final PdfColor color;
  _ScoreBadge(this.label, this.value, this.color);
}

// --- Lightweight localization (self-contained) ---
class _CreativeL10n {
  final bool isArabic;
  _CreativeL10n(this.isArabic);

  String get company => isArabic ? 'الصيدليات المتحدة' : 'United Pharmacies';
  String get reportTitle => isArabic ? 'تقرير التحليل الغذائي' : 'Nutrition Analysis Report';
  String get developer => isArabic ? 'تم التطوير بواسطة الصيدلي الإكلينيكي: إبراهيم شاهين' : 'Developed by Clinical Pharmacist: Ibrahim Shahin';
  String get contact => '+966538500954';

  String get bmi => isArabic ? 'مؤشر كتلة الجسم' : 'BMI';
  String get bodyFat => isArabic ? 'نسبة الدهون' : 'Body Fat';
  String get energy => isArabic ? 'احتياج الطاقة' : 'Energy';
  String get idealWeight => isArabic ? 'الوزن المثالي' : 'Ideal Weight';
  String get kcal => isArabic ? 'سعر حراري' : 'kcal';

  String get macroTitle => isArabic ? 'توزيع المغذيات الكبرى' : 'Macronutrient Distribution';
  String get protein => isArabic ? 'البروتين' : 'Protein';
  String get fat => isArabic ? 'الدهون' : 'Fat';
  String get carbs => isArabic ? 'النشويات' : 'Carbs';
  String get grams => isArabic ? 'جرام' : 'g';

  String get leanMass => isArabic ? 'الكتلة العضلية' : 'Lean Body Mass';
  String get fatMass => isArabic ? 'الكتلة الدهنية' : 'Fat Mass';
  String get boneMass => isArabic ? 'كتلة العظام' : 'Bone Mass';
  String get water => isArabic ? 'مجموع الماء' : 'Total Body Water';
  String get bmr => isArabic ? 'معدل الأيض الأساسي' : 'BMR';
  String get fluid => isArabic ? 'احتياجات السوائل' : 'Fluid Needs';
  String get kg => isArabic ? 'كجم' : 'kg';
  String get liters => isArabic ? 'لتر' : 'L';

  String get adviceTitle => isArabic ? 'التوصيات الغذائية' : 'Nutritional Recommendations';
  String get dontLabel => isArabic ? 'لا تفعل' : "Don't";
  String get doLabel => isArabic ? 'افعل' : 'Do';

  List<String> get dontList => isArabic ? const [
    'لا يوجد تلفزيون أثناء الأكل',
    'لا يوجد سكر - فقط ما يوجد طبيعياً في الفاكهة',
    'لا وجبات خفيفة - باستثناء الخضروات والفواكه',
    'لا تتناول الطعام في المطاعم',
  ] : const [
    'No TV while eating',
    'No sugar - only what is naturally in fruit',
    'No snacks - except vegetables and fruits',
    'Do not eat in restaurants',
  ];

  List<String> get doList => isArabic ? const [
    'تناول وجبة فطور صحية',
    'أكثر من تناول الخضروات والفواكه يومياً',
    'تناول الدهون الصحية - زيت الزيتون والمكسرات',
    'تحرك أكثر! المشي 60 دقيقة أو أكثر كل يوم',
    'تناول طعاماً حقيقياً - طازج وصحي',
  ] : const [
    'Eat a healthy breakfast',
    'Eat more vegetables and fruits daily',
    'Eat healthy fats - olive oil and nuts',
    'Move more! Walk 60+ minutes every day',
    'Eat real food - fresh and healthy',
  ];
}
