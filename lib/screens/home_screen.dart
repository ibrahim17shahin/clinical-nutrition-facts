import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/calculation_provider.dart';
import '../widgets/input_card.dart';
import '../widgets/custom_textfield.dart';
import '../widgets/result_card.dart';
import '../widgets/action_buttons.dart';
import '../widgets/configuration_card.dart';
import '../providers/database_provider.dart';
import '../screens/database_screen.dart';
import '../models/patient_record.dart';
import '../services/pdf_service.dart';
import '../services/creative_pdf_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  HomeScreenState createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController patientNumberController = TextEditingController();
  final TextEditingController dateController = TextEditingController();
  final TextEditingController commentsController = TextEditingController();
  final TextEditingController weightController = TextEditingController();
  final TextEditingController heightController = TextEditingController();
  final TextEditingController ageController = TextEditingController();

  @override
  void initState() {
    super.initState();
    dateController.text = _getCurrentDate();

    // ADD: Initialize providers when the screen is first built
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // The date is pre-filled without typing, so onChanged never fires —
      // push the visible value into the provider explicitly.
      Provider.of<CalculationProvider>(context, listen: false)
          .updateField('date', dateController.text);
      _initializeProviders();
    });
  }

  // ADD: Method to handle provider initialization
  Future<void> _initializeProviders() async {
    final databaseProvider = Provider.of<DatabaseProvider>(context, listen: false);

    _showLoadingDialog('Initializing application...');
    await databaseProvider.init();
    if (mounted) Navigator.of(context).pop(); // Hide loading

    // init() no longer throws - surface the failure instead of leaving a spinner
    if (mounted && databaseProvider.initError != null) {
      _showSnackBar(
        context,
        'Could not open local storage: ${databaseProvider.initError}',
        Colors.red,
      );
    }
  }

  // ADD: Helper to show a loading dialog
  void _showLoadingDialog(String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          content: Row(
            children: [
              const CircularProgressIndicator(),
              const SizedBox(width: 16),
              Text(message),
            ],
          ),
        );
      },
    );
  }

  String _getCurrentDate() {
    final now = DateTime.now();
    return '${now.day}/${now.month}/${now.year}';
  }

  /// The visible date field is the source of truth at save time. Guards
  /// against any path that fills the controller without notifying the
  /// provider (programmatic pre-fill, reset, etc.).
  void _syncDateField(CalculationProvider calcProvider) {
    if (calcProvider.patient.date != dateController.text) {
      calcProvider.updateField('date', dateController.text);
    }
  }

  Future<void> _savePatient(BuildContext context) async {
    final calcProvider = Provider.of<CalculationProvider>(context, listen: false);
    final databaseProvider = Provider.of<DatabaseProvider>(context, listen: false);

    _syncDateField(calcProvider);

    if (!calcProvider.isCalculated || calcProvider.results == null) {
      _showSnackBar(context, 'Please calculate nutrition first!', Colors.red);
      return;
    }

    if (calcProvider.patient.name.isEmpty) {
      _showSnackBar(context, 'Please enter patient name!', Colors.red);
      return;
    }

    if (calcProvider.patient.patientNumber.isEmpty) {
      _showSnackBar(context, 'Please enter patient number!', Colors.red);
      return;
    }

    try {
      final existingPatient =
          databaseProvider.getPatientByNumber(calcProvider.patient.patientNumber);
      if (existingPatient != null) {
        if (!context.mounted) return;
        final shouldUpdate = await _showConfirmationDialog(
          context,
          'Patient with this number already exists. Do you want to update instead?',
        );
        if (!mounted) return;
        if (shouldUpdate) {
          if (!context.mounted) return;
          await _updatePatient(context);
          return;
        } else {
          return;
        }
      }

      await databaseProvider.insertPatient(
        calcProvider.patient,
        calcProvider.results!,
      );
      if (!mounted) return;

      if (!context.mounted) return;
      _showSaveResult(context, databaseProvider, 'Patient saved');
    } catch (e) {
      if (!mounted) return;
      if (!context.mounted) return;
      _showSnackBar(context, 'Failed to save patient: $e', Colors.red);
    }
  }

  Future<void> _updatePatient(BuildContext context) async {
    final calcProvider = Provider.of<CalculationProvider>(context, listen: false);
    final databaseProvider = Provider.of<DatabaseProvider>(context, listen: false);

    _syncDateField(calcProvider);

    if (calcProvider.patient.patientNumber.isEmpty) {
      _showSnackBar(context, 'Please enter patient number to update!', Colors.red);
      return;
    }

    try {
      final existingPatient =
          databaseProvider.getPatientByNumber(calcProvider.patient.patientNumber);
      if (existingPatient == null) {
        if (!context.mounted) return;
        _showSnackBar(context, 'No patient found with this number!', Colors.red);
        return;
      }

      final updatedRecord = PatientRecord.fromInputs(
        id: existingPatient.id,
        patient: calcProvider.patient,
        results: calcProvider.results!,
        createdAt: existingPatient.createdAt,
      );

      await databaseProvider.updatePatient(updatedRecord);
      if (!mounted) return;
      if (!context.mounted) return;
      _showSaveResult(context, databaseProvider, 'Patient updated');
    } catch (e) {
      if (!mounted) return;
      if (!context.mounted) return;
      _showSnackBar(context, 'Failed to update patient: $e', Colors.red);
    }
  }

  Future<void> _deletePatient(BuildContext context) async {
    final calcProvider = Provider.of<CalculationProvider>(context, listen: false);
    final databaseProvider = Provider.of<DatabaseProvider>(context, listen: false);

    if (calcProvider.patient.patientNumber.isEmpty) {
      _showSnackBar(context, 'Please enter patient number to delete!', Colors.red);
      return;
    }

    final confirmed = await _showConfirmationDialog(
      context,
      'Are you sure you want to delete patient ${calcProvider.patient.patientNumber}?',
    );

    if (confirmed) {
      if (!mounted) return;
      try {
        await databaseProvider.deletePatientByNumber(calcProvider.patient.patientNumber);
        if (!mounted) return;
        if (!context.mounted) return;
        _showSnackBar(context, 'Patient deleted successfully!', Colors.green);
        _clearForm(calcProvider);
      } catch (e) {
        if (!mounted) return;
        if (!context.mounted) return;
        _showSnackBar(context, 'Failed to delete patient: $e', Colors.red);
      }
    }
  }

  Future<void> _searchPatient(BuildContext context) async {
    final calcProvider = Provider.of<CalculationProvider>(context, listen: false);
    final databaseProvider = Provider.of<DatabaseProvider>(context, listen: false);

    if (calcProvider.patient.patientNumber.isEmpty) {
      _showSnackBar(context, 'Please enter patient number to search!', Colors.red);
      return;
    }

    try {
      final patient =
          databaseProvider.getPatientByNumber(calcProvider.patient.patientNumber);
      if (patient == null) {
        if (!context.mounted) return;
        _showSnackBar(context, 'No patient found with this number!', Colors.red);
        return;
      }

      _loadPatientData(patient, calcProvider);
      if (!context.mounted) return;
      _showSnackBar(context, 'Patient loaded successfully!', Colors.green);
    } catch (e) {
      if (!mounted) return;
      if (!context.mounted) return;
      _showSnackBar(context, 'Failed to search patient: $e', Colors.red);
    }
  }

  void _loadPatientData(PatientRecord patient, CalculationProvider calcProvider) {
    nameController.text = patient.name;
    patientNumberController.text = patient.patientNumber;
    // Records saved before the date-sync fix have an empty date — fall back
    // to today so a subsequent Update heals them.
    final date = patient.date.isNotEmpty ? patient.date : _getCurrentDate();
    dateController.text = date;
    commentsController.text = patient.comments;
    weightController.text = patient.weight.toString();
    heightController.text = patient.height.toString();
    ageController.text = patient.age.toString();

    calcProvider.updateField('name', patient.name);
    calcProvider.updateField('patientNumber', patient.patientNumber);
    calcProvider.updateField('date', date);
    calcProvider.updateField('comments', patient.comments);
    calcProvider.updateField('weight', patient.weight.toString());
    calcProvider.updateField('height', patient.height.toString());
    calcProvider.updateField('age', patient.age.toString());
    calcProvider.updateField('gender', patient.gender);
    calcProvider.updateField('stressFactor', patient.stressFactor.toString());
    calcProvider.updateField('activityFactor', patient.activityFactor.toString());

    calcProvider.calculateNutrition();
  }

  void _clearForm(CalculationProvider calcProvider) {
    calcProvider.reset();
    nameController.clear();
    patientNumberController.clear();
    dateController.text = _getCurrentDate();
    // reset() emptied the date in the provider; re-sync the pre-filled value.
    calcProvider.updateField('date', dateController.text);
    commentsController.clear();
    weightController.clear();
    heightController.clear();
    ageController.clear();
  }

  void _showPrintDialog(BuildContext context) {
    final provider = Provider.of<CalculationProvider>(context, listen: false);

    if (!provider.isCalculated || provider.results == null) {
      _showSnackBar(context, 'Please calculate nutrition first!', Colors.red);
      return;
    }

    // Capture the screen context: the dialog's own context is deactivated as
    // soon as the dialog pops, so PDF generation must not use it.
    final screenContext = context;
    bool creative = false;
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
                  const Text('Design / التصميم', style: TextStyle(fontWeight: FontWeight.bold)),
                  RadioListTile<bool>(
                    title: const Text('Classic (original)'),
                    value: false,
                    groupValue: creative,
                    activeColor: Colors.green,
                    onChanged: (v) => setInner(() => creative = v ?? false),
                  ),
                  RadioListTile<bool>(
                    title: const Text('Creative (modern)'),
                    value: true,
                    groupValue: creative,
                    activeColor: Colors.green,
                    onChanged: (v) => setInner(() => creative = v ?? true),
                  ),
                  const Divider(),
                  const Text('Language / اللغة', style: TextStyle(fontWeight: FontWeight.bold)),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      TextButton(
                        onPressed: () async {
                          Navigator.of(dialogCtx).pop();
                          await _generatePdf(screenContext, false, creative);
                        },
                        child: const Text('English'),
                      ),
                      TextButton(
                        onPressed: () async {
                          Navigator.of(dialogCtx).pop();
                          await _generatePdf(screenContext, true, creative);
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

  Future<void> _generatePdf(BuildContext context, bool isArabic, [bool creative = false]) async {
    final provider = Provider.of<CalculationProvider>(context, listen: false);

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

      if (creative) {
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
      if (!mounted) return;

      if (!context.mounted) return;
      if (Navigator.canPop(context)) {
        Navigator.of(context).pop();
      }
      if (!context.mounted) return;
      _showSnackBar(context, 'PDF generated successfully!', Colors.green);

    } catch (e) {
      if (!mounted) return;
      if (!context.mounted) return;
      if (Navigator.canPop(context)) {
        Navigator.of(context).pop();
      }
      if (!context.mounted) return;
      _showSnackBar(context, 'Failed to generate PDF: $e', Colors.red);
    }
  }

  void _showSnackBar(BuildContext context, String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  /// Success feedback that also tells the user whether the record reached
  /// Supabase or is only stored on this device until the next sync.
  void _showSaveResult(
    BuildContext context,
    DatabaseProvider databaseProvider,
    String action,
  ) {
    if (databaseProvider.cloudEnabled && !databaseProvider.cloudSynced) {
      _showSnackBar(
        context,
        '$action on this device — will sync to the cloud when online.',
        Colors.orange,
      );
    } else {
      _showSnackBar(context, '$action successfully!', Colors.green);
    }
  }

  Future<bool> _showConfirmationDialog(BuildContext context, String message) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Confirmation'),
          content: Text(message),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('OK', style: TextStyle(color: Colors.green)),
            ),
          ],
        );
      },
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Nutrition Calculator',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 18,
            color: Colors.white,
          ),
        ),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.people),
            tooltip: 'View Database',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const DatabaseScreen()),
              );
            },
          ),
        ],
      ),
      body: Consumer2<CalculationProvider, DatabaseProvider>( // <-- CHANGE: Use Consumer2
        builder: (context, calcProvider, databaseProvider, child) {
          // ADD: Check if database is initialized
          if (!databaseProvider.isInitialized) {
            final initError = databaseProvider.initError;
            if (initError == null) {
              return const Center(
                child: CircularProgressIndicator(),
              );
            }

            // Storage failed to open: offer a retry instead of spinning forever
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.storage_rounded, color: Colors.red, size: 40),
                    const SizedBox(height: 12),
                    const Text(
                      'Could not open local storage.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      initError,
                      textAlign: TextAlign.center,
                      maxLines: 4,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.grey[700], fontSize: 13),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () => databaseProvider.init(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const ConfigurationCard(),

                const SizedBox(height: 16),

                InputCard(
                  title: 'Patient Information',
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: CustomTextField(
                            hintText: 'Patient Name',
                            controller: nameController,
                            onChanged: (value) => calcProvider.updateField('name', value),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: CustomTextField(
                            hintText: 'Patient No',
                            controller: patientNumberController,
                            keyboardType: TextInputType.number,
                            onChanged: (value) => calcProvider.updateField('patientNumber', value),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: CustomTextField(
                            hintText: 'Date',
                            controller: dateController,
                            onChanged: (value) => calcProvider.updateField('date', value),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: CustomTextField(
                            hintText: 'Comments',
                            controller: commentsController,
                            onChanged: (value) => calcProvider.updateField('comments', value),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                InputCard(
                  title: 'Body Measurements',
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: CustomTextField(
                            hintText: 'Weight (kg)',
                            controller: weightController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (value) => calcProvider.updateField('weight', value),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: CustomTextField(
                            hintText: 'Height (cm)',
                            controller: heightController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            onChanged: (value) => calcProvider.updateField('height', value),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: CustomTextField(
                            hintText: 'Age',
                            controller: ageController,
                            keyboardType: TextInputType.number,
                            onChanged: (value) => calcProvider.updateField('age', value),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                ActionButtons(
                  onCalculate: () {
                    try {
                      calcProvider.calculateNutrition();
                      _showSnackBar(context, 'Calculation completed successfully!', Colors.green);
                    } catch (e) {
                      _showSnackBar(context, e.toString(), Colors.red);
                    }
                  },
                  onSave: () => _savePatient(context),
                  onNew: () => _clearForm(calcProvider),
                  onSearch: () => _searchPatient(context),
                  onUpdate: () => _updatePatient(context),
                  onDelete: () => _deletePatient(context),
                  onViewDB: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const DatabaseScreen()),
                    );
                  },
                  onPrint: () => _showPrintDialog(context),
                ),

                const SizedBox(height: 16),

                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.calculate),
                    label: const Text(
                      'Calculate Nutrition',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    onPressed: () {
                      try {
                        calcProvider.calculateNutrition();
                        _showSnackBar(context, 'Calculation completed successfully!', Colors.green);
                      } catch (e) {
                        _showSnackBar(context, e.toString(), Colors.red);
                      }
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 16),

                if (calcProvider.isCalculated && calcProvider.results != null)
                  ResultCard(results: calcProvider.results!),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  void dispose() {
    nameController.dispose();
    patientNumberController.dispose();
    dateController.dispose();
    commentsController.dispose();
    weightController.dispose();
    heightController.dispose();
    ageController.dispose();
    super.dispose();
  }
}
