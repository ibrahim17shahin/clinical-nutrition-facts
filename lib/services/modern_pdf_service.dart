import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

import '../models/nutrition_result.dart';
import '../models/patient_model.dart';

/// "Modern" report design (InBody-style): navy hero band, score cards,
/// body composition bars, macro split bar, detail table. English + Arabic.
/// Same entry points as PdfService / CreativePdfService.
class ModernPdfService {
  ModernPdfService._();

  static const PdfColor _navy = PdfColor.fromInt(0xFF0B2545);
  static const PdfColor _blue = PdfColor.fromInt(0xFF13A4C7);
  static const PdfColor _ink = PdfColor.fromInt(0xFF0F172A);
  static const PdfColor _muted = PdfColor.fromInt(0xFF64748B);
  static const PdfColor _card = PdfColor.fromInt(0xFFF1F5F9);
  static const PdfColor _line = PdfColor.fromInt(0xFFE2E8F0);
  static const PdfColor _green = PdfColor.fromInt(0xFF10B981);
  static const PdfColor _amber = PdfColor.fromInt(0xFFF59E0B);
  static const PdfColor _red = PdfColor.fromInt(0xFFEF4444);
  static const PdfColor _violet = PdfColor.fromInt(0xFF7C3AED);

  static pw.Font? _roboto;
  static pw.Font? _arabic;
  static pw.MemoryImage? _logo;
  static bool _loaded = false;

  static Future<void> _loadAssets() async {
    if (_loaded) return;
    try {
      final d = await rootBundle.load('lib/assets/fonts/NotoNaskhArabic-Regular.ttf');
      _arabic = pw.Font.ttf(d);
    } catch (e) {
      debugPrint('Modern PDF: Arabic font error: $e');
    }
    try {
      final d = await rootBundle.load('lib/assets/fonts/Roboto-Regular.ttf');
      _roboto = pw.Font.ttf(d);
    } catch (e) {
      debugPrint('Modern PDF: Roboto font error: $e');
    }
    try {
      final d = await rootBundle.load('lib/assets/images/logo4.png');
      _logo = pw.MemoryImage(d.buffer.asUint8List());
    } catch (e) {
      debugPrint('Modern PDF: logo error: $e');
    }
    _loaded = true;
  }

  static Future<Uint8List> generatePDF({
    required PatientModel patient,
    required NutritionResult results,
    required bool isArabic,
  }) async {
    await _loadAssets();
    final t = _T(isArabic);

    final base = (isArabic && _arabic != null)
        ? _arabic!
        : (_roboto ?? pw.Font.helvetica());
    final fallback = <pw.Font>[
      if (_roboto != null) _roboto!,
      if (_arabic != null) _arabic!,
    ];

    final pdf = pw.Document(
      theme: pw.ThemeData.withFont(
        base: base,
        bold: base,
        fontFallback: fallback,
      ),
    );

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(32, 28, 32, 28),
        textDirection: isArabic ? pw.TextDirection.rtl : pw.TextDirection.ltr,
        footer: (ctx) => _footer(ctx, t),
        build: (ctx) => [
          _hero(patient, t),
          pw.SizedBox(height: 16),
          _scoreRow(patient, results, t),
          pw.SizedBox(height: 18),
          _section(t.bodyComposition),
          _composition(patient, results, t),
          pw.SizedBox(height: 18),
          _section(t.macros),
          _macroBar(results, t),
          pw.SizedBox(height: 18),
          _section(t.details),
          _detailTable(results, t),
          pw.SizedBox(height: 18),
          _section(t.advice),
          _advice(t),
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
    final bytes = await generatePDF(
      patient: patient,
      results: results,
      isArabic: isArabic,
    );
    await Printing.layoutPdf(
      onLayout: (_) => Future.value(bytes),
      name: 'Nutrition Report',
    );
  }

  // ---------------------------------------------------------------- widgets

  static pw.Widget _hero(PatientModel p, _T t) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(18),
      decoration: pw.BoxDecoration(
        color: _navy,
        borderRadius: pw.BorderRadius.circular(14),
      ),
      child: pw.Row(
        crossAxisAlignment: pw.CrossAxisAlignment.center,
        children: [
          if (_logo != null)
            pw.Container(
              width: 46,
              height: 46,
              padding: const pw.EdgeInsets.all(4),
              decoration: pw.BoxDecoration(
                color: PdfColors.white,
                borderRadius: pw.BorderRadius.circular(10),
              ),
              child: pw.Image(_logo!, fit: pw.BoxFit.contain),
            ),
          if (_logo != null) pw.SizedBox(width: 12),
          pw.Expanded(
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(t.title,
                    style: const pw.TextStyle(color: PdfColors.white, fontSize: 18)),
                pw.SizedBox(height: 4),
                pw.Text(p.name.isEmpty ? '-' : p.name,
                    style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 12)),
              ],
            ),
          ),
          pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              pw.Text('${t.patientNo}: ${p.patientNumber}',
                  style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 9)),
              pw.SizedBox(height: 3),
              pw.Text(p.date,
                  style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 9)),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _scoreRow(PatientModel p, NutritionResult r, _T t) {
    final bmiS = _bmiStatus(r.bmi);
    final fatS = _fatStatus(r.fatPercentage, p.gender);
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        _scoreCard(t.bmi, r.bmi.toStringAsFixed(1), '', t.status(bmiS), _statusColor(bmiS)),
        pw.SizedBox(width: 8),
        _scoreCard(t.bodyFat, r.fatPercentage.toStringAsFixed(1), '%', t.status(fatS), _statusColor(fatS)),
        pw.SizedBox(width: 8),
        _scoreCard(t.energy, r.totalDailyRequirements.toStringAsFixed(0), t.kcal, '', _blue),
        pw.SizedBox(width: 8),
        _scoreCard(t.idealWeight, r.idealBodyWeight.toStringAsFixed(1), t.kg, '', _violet),
      ],
    );
  }

  static pw.Widget _scoreCard(
      String label, String value, String unit, String status, PdfColor color) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(10),
        decoration: pw.BoxDecoration(
          color: _card,
          border: pw.Border(top: pw.BorderSide(color: color, width: 3)),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(label, style: const pw.TextStyle(color: _muted, fontSize: 9)),
            pw.SizedBox(height: 6),
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.end,
              children: [
                pw.Text(value, style: const pw.TextStyle(color: _ink, fontSize: 20)),
                pw.SizedBox(width: 3),
                pw.Text(unit, style: const pw.TextStyle(color: _muted, fontSize: 9)),
              ],
            ),
            if (status.isNotEmpty) pw.SizedBox(height: 4),
            if (status.isNotEmpty)
              pw.Text(status, style: pw.TextStyle(color: color, fontSize: 9)),
          ],
        ),
      ),
    );
  }

  static pw.Widget _section(String title) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 8),
      child: pw.Row(
        children: [
          pw.Container(width: 4, height: 14, color: _blue),
          pw.SizedBox(width: 6),
          pw.Text(title, style: const pw.TextStyle(color: _navy, fontSize: 13)),
        ],
      ),
    );
  }

  /// One horizontal bar: label, value text, and a filled track.
  static pw.Widget _barRow(
      String label, String valueText, double fraction, PdfColor color) {
    final f = fraction.isNaN ? 0.0 : fraction.clamp(0.0, 1.0);
    final fill = (f * 1000).round().clamp(1, 1000);
    final rest = 1000 - fill;
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 9),
      child: pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(label, style: const pw.TextStyle(color: _ink, fontSize: 10)),
              pw.Text(valueText, style: const pw.TextStyle(color: _muted, fontSize: 10)),
            ],
          ),
          pw.SizedBox(height: 4),
          pw.ClipRRect(
            horizontalRadius: 4,
            verticalRadius: 4,
            child: pw.Container(
              height: 8,
              color: _line,
              child: pw.Row(
                children: [
                  pw.Expanded(flex: fill, child: pw.Container(color: color)),
                  if (rest > 0) pw.Expanded(flex: rest, child: pw.Container()),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _composition(PatientModel p, NutritionResult r, _T t) {
    final w = p.weight <= 0 ? 1.0 : p.weight;
    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _line),
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: pw.Column(
        children: [
          _barRow(t.lean, '${r.leanBodyMass.toStringAsFixed(1)} ${t.kg}', r.leanBodyMass / w, _green),
          _barRow(t.fatMass,
              '${r.fatMass.toStringAsFixed(1)} ${t.kg}  (${r.fatPercentage.toStringAsFixed(1)}%)',
              r.fatMass / w, _amber),
          _barRow(t.bone, '${r.boneMass.toStringAsFixed(1)} ${t.kg}', r.boneMass / w, _violet),
          _barRow(t.water, '${r.totalBodyWater.toStringAsFixed(1)} ${t.liters}', r.totalBodyWater / w, _blue),
          pw.Align(
            alignment: pw.Alignment.centerLeft,
            child: pw.Text('${t.weight}: ${p.weight.toStringAsFixed(1)} ${t.kg}   |   ${t.height}: ${p.height.toStringAsFixed(0)} ${t.cm}   |   ${t.age}: ${p.age}',
                style: const pw.TextStyle(color: _muted, fontSize: 9)),
          ),
        ],
      ),
    );
  }

  static pw.Widget _macroBar(NutritionResult r, _T t) {
    final total = r.proteinCalories + r.fatCalories + r.carbCalories;
    final safe = total <= 0 ? 1.0 : total;
    final pp = r.proteinCalories / safe * 100;
    final fp = r.fatCalories / safe * 100;
    final cp = r.carbCalories / safe * 100;
    int fl(double v) => (v * 10).round().clamp(1, 1000);

    pw.Widget legend(String name, String grams, double pct, PdfColor c) {
      return pw.Expanded(
        child: pw.Row(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(width: 8, height: 8, margin: const pw.EdgeInsets.only(top: 2), color: c),
            pw.SizedBox(width: 5),
            pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Text(name, style: const pw.TextStyle(color: _ink, fontSize: 10)),
                pw.Text('$grams ${t.grams}', style: const pw.TextStyle(color: _muted, fontSize: 9)),
                pw.Text('${pct.toStringAsFixed(0)}%', style: const pw.TextStyle(color: _muted, fontSize: 9)),
              ],
            ),
          ],
        ),
      );
    }

    return pw.Container(
      padding: const pw.EdgeInsets.all(12),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _line),
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: pw.Column(
        children: [
          pw.ClipRRect(
            horizontalRadius: 5,
            verticalRadius: 5,
            child: pw.Container(
              height: 14,
              child: pw.Row(
                children: [
                  pw.Expanded(flex: fl(pp), child: pw.Container(color: _blue)),
                  pw.Expanded(flex: fl(fp), child: pw.Container(color: _green)),
                  pw.Expanded(flex: fl(cp), child: pw.Container(color: _amber)),
                ],
              ),
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Row(
            children: [
              legend(t.protein, r.proteinNeeds.toStringAsFixed(0), pp, _blue),
              legend(t.fat, r.fatNeeds.toStringAsFixed(0), fp, _green),
              legend(t.carbs, r.carbNeeds.toStringAsFixed(0), cp, _amber),
            ],
          ),
        ],
      ),
    );
  }

  static pw.Widget _detailTable(NutritionResult r, _T t) {
    final rows = <List<String>>[
      [t.bmr, '${r.basalEnergyExpenditure.toStringAsFixed(0)} ${t.kcal}'],
      [t.energy, '${r.totalDailyRequirements.toStringAsFixed(0)} ${t.kcal}'],
      // fluidNeeds is calculated in millilitres (1500 + (weight - 20) * 20).
      [t.fluid, '${r.fluidNeeds.toStringAsFixed(0)} ${t.ml}'],
      [t.protein, '${r.proteinNeeds.toStringAsFixed(1)} ${t.grams}  (${r.proteinCalories.toStringAsFixed(0)} ${t.kcal})'],
      [t.fat, '${r.fatNeeds.toStringAsFixed(1)} ${t.grams}  (${r.fatCalories.toStringAsFixed(0)} ${t.kcal})'],
      [t.carbs, '${r.carbNeeds.toStringAsFixed(1)} ${t.grams}  (${r.carbCalories.toStringAsFixed(0)} ${t.kcal})'],
    ];
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: _line),
        borderRadius: pw.BorderRadius.circular(12),
      ),
      child: pw.Column(
        children: [
          for (var i = 0; i < rows.length; i++)
            pw.Container(
              color: i.isEven ? _card : PdfColors.white,
              padding: const pw.EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(rows[i][0], style: const pw.TextStyle(color: _ink, fontSize: 10)),
                  pw.Text(rows[i][1], style: const pw.TextStyle(color: _muted, fontSize: 10)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  static pw.Widget _advice(_T t) {
    pw.Widget col(String title, List<String> items, PdfColor c) {
      return pw.Expanded(
        child: pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            color: _card,
            border: pw.Border(top: pw.BorderSide(color: c, width: 3)),
          ),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text(title, style: pw.TextStyle(color: c, fontSize: 11)),
              pw.SizedBox(height: 6),
              for (final s in items)
                pw.Padding(
                  padding: const pw.EdgeInsets.only(bottom: 4),
                  child: pw.Text('- $s', style: const pw.TextStyle(color: _ink, fontSize: 8.5)),
                ),
            ],
          ),
        ),
      );
    }

    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        col(t.doText, t.doList, _green),
        pw.SizedBox(width: 8),
        col(t.dontText, t.dontList, _red),
      ],
    );
  }

  static pw.Widget _footer(pw.Context ctx, _T t) {
    return pw.Container(
      margin: const pw.EdgeInsets.only(top: 8),
      padding: const pw.EdgeInsets.only(top: 6),
      decoration: const pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: _line)),
      ),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(t.title, style: const pw.TextStyle(color: _muted, fontSize: 8)),
          pw.Text('${t.page} ${ctx.pageNumber}/${ctx.pagesCount}',
              style: const pw.TextStyle(color: _muted, fontSize: 8)),
        ],
      ),
    );
  }

  // ------------------------------------------------------------ status logic

  static String _bmiStatus(double bmi) {
    if (bmi < 18.5) return 'low';
    if (bmi < 25) return 'normal';
    if (bmi < 30) return 'high';
    return 'very_high';
  }

  static String _fatStatus(double f, String gender) {
    final male = gender.toLowerCase() == 'male';
    if (male) {
      if (f < 6) return 'low';
      if (f < 18) return 'good';
      if (f < 25) return 'acceptable';
      return 'high';
    }
    if (f < 14) return 'low';
    if (f < 25) return 'good';
    if (f < 32) return 'acceptable';
    return 'high';
  }

  static PdfColor _statusColor(String s) {
    switch (s) {
      case 'normal':
      case 'good':
        return _green;
      case 'acceptable':
      case 'low':
        return _amber;
      default:
        return _red;
    }
  }
}

class _T {
  final bool ar;
  _T(this.ar);

  String get title => ar ? 'تقرير التحليل الغذائي' : 'Nutrition Analysis Report';
  String get patientNo => ar ? 'رقم المريض' : 'Patient No';
  String get page => ar ? 'صفحة' : 'Page';
  String get bodyComposition => ar ? 'تكوين الجسم' : 'Body Composition';
  String get macros => ar ? 'توزيع المغذيات الكبرى' : 'Macronutrient Split';
  String get details => ar ? 'التحليل المفصل' : 'Detailed Analysis';
  String get advice => ar ? 'التوصيات الغذائية' : 'Nutritional Recommendations';
  String get bmi => ar ? 'مؤشر كتلة الجسم' : 'BMI';
  String get bodyFat => ar ? 'نسبة الدهون' : 'Body Fat';
  String get energy => ar ? 'احتياج الطاقة' : 'Energy Needs';
  String get idealWeight => ar ? 'الوزن المثالي' : 'Ideal Weight';
  String get lean => ar ? 'الكتلة العضلية' : 'Lean Body Mass';
  String get fatMass => ar ? 'الكتلة الدهنية' : 'Fat Mass';
  String get bone => ar ? 'كتلة العظام' : 'Bone Mass';
  String get water => ar ? 'مجموع الماء في الجسم' : 'Total Body Water';
  String get bmr => ar ? 'معدل الأيض الأساسي' : 'Basal Metabolic Rate (BMR)';
  String get fluid => ar ? 'احتياجات السوائل' : 'Fluid Needs';
  String get protein => ar ? 'البروتين' : 'Protein';
  String get fat => ar ? 'الدهون' : 'Fat';
  String get carbs => ar ? 'النشويات' : 'Carbs';
  String get weight => ar ? 'الوزن' : 'Weight';
  String get height => ar ? 'الطول' : 'Height';
  String get age => ar ? 'العمر' : 'Age';
  String get kg => ar ? 'كجم' : 'kg';
  String get cm => ar ? 'سم' : 'cm';
  String get kcal => ar ? 'سعر حراري' : 'kcal';
  String get liters => ar ? 'لتر' : 'L';
  String get ml => ar ? 'مل' : 'ml';
  String get grams => ar ? 'جرام' : 'g';
  String get doText => ar ? 'افعل' : 'Do';
  String get dontText => ar ? 'لا تفعل' : "Don't";

  String status(String s) {
    switch (s) {
      case 'low':
        return ar ? 'منخفض' : 'Low';
      case 'normal':
        return ar ? 'طبيعي' : 'Normal';
      case 'good':
        return ar ? 'جيد' : 'Good';
      case 'acceptable':
        return ar ? 'مقبول' : 'Acceptable';
      default:
        return ar ? 'مرتفع' : 'High';
    }
  }

  List<String> get dontList => ar
      ? [
          'لا تشاهد التلفاز أثناء الأكل',
          'لا سكر - فقط ما يوجد طبيعيا في الفاكهة',
          'لا وجبات خفيفة - باستثناء الخضروات والفواكه',
          'لا تتناول الطعام في المطاعم إلا إذا كانت الوجبة مناسبة للبرنامج',
        ]
      : [
          'No TV while eating',
          'No sugar - only what is naturally in fruit',
          'No snacks - except vegetables and fruits',
          'Do not eat in restaurants unless the meal suits the program',
        ];

  List<String> get doList => ar
      ? [
          'تناول وجبة فطور صحية',
          'أكثر من الخضروات والفواكه يوميا',
          'تناول الدهون الصحية: زيت الزيتون والمكسرات',
          'تحرك أكثر: 60 دقيقة مشي أو رياضة يوميا',
          'تناول طعاما حقيقيا، معظمه طازج',
          'لحوم معتدلة ومنتجات ألبان قليلة الدسم',
        ]
      : [
          'Eat a healthy breakfast',
          'Eat more vegetables and fruits daily',
          'Eat healthy fats: olive oil and nuts',
          'Move more: 60 minutes of walking or exercise daily',
          'Eat real food, mostly fresh',
          'Moderate meat and low-fat dairy',
        ];
}
