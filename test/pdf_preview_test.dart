// Generates preview PDFs of both report designs so they can be compared
// outside the app. Run with: flutter test test/pdf_preview_test.dart
//
// Output: build/pdf_preview/{classic,creative}-{en,ar}.pdf

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:nutritionfactsflutter1/models/patient_model.dart';
import 'package:nutritionfactsflutter1/services/calculator_service.dart';
import 'package:nutritionfactsflutter1/services/creative_pdf_service.dart';
import 'package:nutritionfactsflutter1/services/pdf_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('generate PDF previews', () async {
    final patient = PatientModel(
      name: 'Preview Patient',
      patientNumber: 'P-001',
      date: '2/12/2026',
      comments: 'Sample record for design comparison',
      weight: 73,
      height: 168,
      age: 30,
      gender: 'male',
      stressFactor: 1.2,
      activityFactor: 1.3,
    );

    final results = CalculatorService.calculateAllMetrics(
      weight: patient.weight,
      height: patient.height,
      age: patient.age,
      gender: patient.gender,
      stressFactor: patient.stressFactor,
      activityFactor: patient.activityFactor,
    );

    const outDir = 'build/pdf_preview';
    Directory(outDir).createSync(recursive: true);

    for (final arabic in [false, true]) {
      final suffix = arabic ? 'ar' : 'en';

      final classic = await PdfService.generatePDF(
        patient: patient,
        results: results,
        isArabic: arabic,
      );
      File('$outDir/classic-$suffix.pdf').writeAsBytesSync(classic);

      final creative = await CreativePdfService.generatePDF(
        patient: patient,
        results: results,
        isArabic: arabic,
      );
      File('$outDir/creative-$suffix.pdf').writeAsBytesSync(creative);
    }

    final expected = ['classic-en.pdf', 'classic-ar.pdf', 'creative-en.pdf', 'creative-ar.pdf'];
    for (final name in expected) {
      expect(
        File('$outDir/$name').existsSync(),
        isTrue,
        reason: '$name should have been generated',
      );
    }
  });
}
