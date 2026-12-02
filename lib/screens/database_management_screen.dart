import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
// For Clipboard
import '../models/patient_record.dart';
import '../providers/database_provider.dart';
import '../services/export_service.dart'; // Create this service file

class DatabaseManagementScreen extends StatefulWidget {
  const DatabaseManagementScreen({super.key});

  @override
  DatabaseManagementScreenState createState() => DatabaseManagementScreenState();
}

class DatabaseManagementScreenState extends State<DatabaseManagementScreen> {
  bool _isExporting = false;

  Future<void> _exportData(String format) async {
    if (_isExporting) return;

    setState(() {
      _isExporting = true;
    });

    try {
      final databaseProvider = Provider.of<DatabaseProvider>(context, listen: false);
      final patients = databaseProvider.patients;

      if (patients.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No patient data available for export')),
        );
        return;
      }

      String data;
      String fileName;

      if (format == 'csv') {
        data = _convertToCsv(patients);
        fileName = 'nutrition_patients_${_getTimestamp()}.csv';
      } else {
        data = _convertToJson(patients);
        fileName = 'nutrition_patients_${_getTimestamp()}.json';
      }

      await ExportService.exportData(
        context: context,
        data: data,
        fileName: fileName,
        format: format,
      );

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Export failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
        });
      }
    }
  }

  Future<void> _copyToClipboard(String format) async {
    try {
      final databaseProvider = Provider.of<DatabaseProvider>(context, listen: false);
      final patients = databaseProvider.patients;

      if (patients.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No data to export')),
        );
        return;
      }

      String data;
      if (format == 'csv') {
        data = _convertToCsv(patients);
      } else {
        data = _convertToJson(patients);
      }

      await ExportService.copyToClipboard(data, context);

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('❌ Copy failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _convertToCsv(List<PatientRecord> patients) {
    if (patients.isEmpty) return '';

    final headers = [
      'ID', 'Name', 'Patient Number', 'Date', 'Age', 'Gender',
      'Weight (kg)', 'Height (cm)', 'BMI', 'BMI Status',
      'Stress Factor', 'Activity Factor', 'Comments',
      'Ideal Body Weight', 'Basal Energy Expenditure', 'Total Daily Requirements',
      'Lean Body Mass', 'Fat Mass', 'Fat Percentage', 'Total Body Water',
      'Bone Mass', 'Fluid Needs', 'Protein Needs', 'Protein Calories',
      'Fat Needs', 'Fat Calories', 'Carb Needs', 'Carb Calories', 'Created At'
    ];

    final csvData = StringBuffer();
    csvData.writeln(headers.join(','));

    for (final patient in patients) {
      final row = [
        patient.id,
        '"${patient.name.replaceAll('"', '""')}"',
        '"${patient.patientNumber.replaceAll('"', '""')}"',
        patient.date,
        patient.age.toString(),
        patient.gender,
        patient.weight.toString(),
        patient.height.toString(),
        patient.bmi.toStringAsFixed(2),
        '"${patient.bmiStatus.replaceAll('"', '""')}"',
        patient.stressFactor.toString(),
        patient.activityFactor.toString(),
        '"${patient.comments.replaceAll('"', '""')}"',
        patient.idealBodyWeight.toStringAsFixed(2),
        patient.basalEnergyExpenditure.toStringAsFixed(2),
        patient.totalDailyRequirements.toStringAsFixed(2),
        patient.leanBodyMass.toStringAsFixed(2),
        patient.fatMass.toStringAsFixed(2),
        patient.fatPercentage.toStringAsFixed(2),
        patient.totalBodyWater.toStringAsFixed(2),
        patient.boneMass.toStringAsFixed(2),
        patient.fluidNeeds.toStringAsFixed(2),
        patient.proteinNeeds.toStringAsFixed(2),
        patient.proteinCalories.toStringAsFixed(2),
        patient.fatNeeds.toStringAsFixed(2),
        patient.fatCalories.toStringAsFixed(2),
        patient.carbNeeds.toStringAsFixed(2),
        patient.carbCalories.toStringAsFixed(2),
        patient.createdAt,
      ];
      csvData.writeln(row.join(','));
    }

    return csvData.toString();
  }

  String _convertToJson(List<PatientRecord> patients) {
    final jsonList = patients.map((patient) => patient.toMap()).toList();
    return const JsonEncoder.withIndent('  ').convert(jsonList);
  }


  String _getTimestamp() {
    final now = DateTime.now();
    return '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final databaseProvider = Provider.of<DatabaseProvider>(context);
    final patientCount = databaseProvider.patients.length;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Data Management'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Statistics Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const Icon(Icons.people, size: 40, color: Colors.green),
                    const SizedBox(width: 16),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Patient Records',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        Text(
                          '$patientCount patients in database',
                          style: TextStyle(fontSize: 16, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Export Section
            const Text(
              'Export Data',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Export your patient data to CSV or JSON format for backup or analysis.',
              style: TextStyle(color: Colors.grey[600]),
            ),

            const SizedBox(height: 16),

            // Export Options
            Row(
              children: [
                Expanded(
                  child: _buildExportCard(
                    'CSV',
                    'Export to Excel/Sheets',
                    Icons.table_chart,
                    Colors.blue,
                    'csv',
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildExportCard(
                    'JSON',
                    'Export for Backup',
                    Icons.code,
                    Colors.orange,
                    'json',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Platform-specific instructions
            _buildInstructions(),
          ],
        ),
      ),
    );
  }

  Widget _buildExportCard(String title, String subtitle, IconData icon, Color color, String format) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(subtitle, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey[600])),
            const SizedBox(height: 12),
            if (_isExporting)
              const CircularProgressIndicator()
            else
              Column(
                children: [
                  ElevatedButton(
                    onPressed: () => _exportData(format),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: color,
                      foregroundColor: Colors.white,
                    ),
                    child: const Text('Export'),
                  ),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => _copyToClipboard(format),
                    child: const Text('Copy to Clipboard'),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildInstructions() {
    return Card(
      color: Colors.blue[50],
      child: const Padding(
        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '📋 Instructions:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            SizedBox(height: 8),
            Text('• CSV: Open in Excel, Google Sheets, or any spreadsheet software'),
            Text('• JSON: Use for backup or import into other applications'),
            Text('• Export: Downloads file (web) or shares via system share sheet (mobile/desktop)'),
            Text('• Copy: Copies data to clipboard for quick pasting'),
          ],
        ),
      ),
    );
  }
}