import 'package:flutter/material.dart';
import 'package:nutritionfactsflutter1/screens/database_management_screen.dart';
import 'package:provider/provider.dart';
import '../providers/database_provider.dart';
import '../providers/calculation_provider.dart';
import '../models/patient_record.dart';

class DatabaseScreen extends StatefulWidget {
  const DatabaseScreen({super.key});

  @override
  DatabaseScreenState createState() => DatabaseScreenState();
}

class DatabaseScreenState extends State<DatabaseScreen> {
  final TextEditingController _searchController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  bool _isSigningIn = false;
  List<PatientRecord> _filteredPatients = [];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadPatients();
    });
  }

  Future<void> _loadPatients() async {
    try {
      final databaseProvider =
          Provider.of<DatabaseProvider>(context, listen: false);
      await databaseProvider.loadAllPatients();
      if (!mounted) return;
      setState(() {
        _filteredPatients = databaseProvider.patients;
      });
      final loadError = databaseProvider.loadError;
      if (loadError != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Some records could not be read: $loadError'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (error) {
      debugPrint('Error loading patients: $error');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading patients: $error'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _searchPatients(String query) {
    final databaseProvider =
        Provider.of<DatabaseProvider>(context, listen: false);
    setState(() {
      _filteredPatients = databaseProvider.searchPatients(query);
    });
  }

  /// Admin sign-in: unlocks reads from the online database (RLS only grants
  /// SELECT to the `authenticated` role).
  Future<void> _signIn() async {
    final databaseProvider =
        Provider.of<DatabaseProvider>(context, listen: false);
    setState(() => _isSigningIn = true);
    try {
      await databaseProvider.signIn(
        _emailController.text,
        _passwordController.text,
      );
      if (!mounted) return;
      _passwordController.clear();
      // Reads are allowed now — pull the online records.
      await _loadPatients();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Signed in — online records loaded'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Sign-in failed: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSigningIn = false);
    }
  }

  Future<void> _signOut() async {
    final databaseProvider =
        Provider.of<DatabaseProvider>(context, listen: false);
    await databaseProvider.signOut();
    if (!mounted) return;
    // Back to local-cache-only reads.
    await _loadPatients();
  }

  void _loadPatientToCalculator(PatientRecord patient, CalculationProvider calcProvider) {
    calcProvider.updateField('name', patient.name);
    calcProvider.updateField('patientNumber', patient.patientNumber);
    calcProvider.updateField('date', patient.date);
    calcProvider.updateField('comments', patient.comments);
    calcProvider.updateField('weight', patient.weight.toString());
    calcProvider.updateField('height', patient.height.toString());
    calcProvider.updateField('age', patient.age.toString());
    calcProvider.updateField('gender', patient.gender);
    calcProvider.updateField('stressFactor', patient.stressFactor.toString());
    calcProvider.updateField('activityFactor', patient.activityFactor.toString());

    try {
      calcProvider.calculateNutrition();
    } catch (e) {
      // A record with missing measurements should not crash the screen —
      // the fields are loaded, so let the user fix them on the home screen.
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not recalculate: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
    Navigator.pop(context);
  }

  Future<void> _deletePatient(String id, String name) async { // Changed to String
    if (id.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Cannot delete patient: Invalid ID'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Delete Patient'),
          content: Text('Are you sure you want to delete $name?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Delete', style: TextStyle(color: Colors.red)),
            ),
          ],
        );
      },
    );

    if (!mounted) return;
    if (confirmed == true) {
      try {
        await Provider.of<DatabaseProvider>(context, listen: false).deletePatient(id);
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Patient deleted successfully'),
            backgroundColor: Colors.green,
          ),
        );
        await _loadPatients();
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Failed to delete patient: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final databaseProvider = Provider.of<DatabaseProvider>(context);
    final calculationProvider = Provider.of<CalculationProvider>(context, listen: false);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Patient Database'),
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.import_export),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const DatabaseManagementScreen()),
              );
            },
            tooltip: 'Import/Export',
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPatients,
          ),
          if (databaseProvider.isAdmin)
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Sign out (${databaseProvider.adminEmail ?? 'admin'})',
              onPressed: _signOut,
            ),
        ],
      ),
      body: Column(
        children: [
          _buildAdminGate(databaseProvider),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name or patient number...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onChanged: _searchPatients,
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Total Patients: ${_filteredPatients.length}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.grey[600],
                  ),
                ),
                if (databaseProvider.isLoading)
                  const CircularProgressIndicator(),
              ],
            ),
          ),
          Expanded(
            child: _filteredPatients.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.people_outline,
                    size: 64,
                    color: Colors.grey[400],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    databaseProvider.isLoading ? 'Loading...' : 'No patients found',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            )
                : ListView.builder(
              itemCount: _filteredPatients.length,
              itemBuilder: (context, index) {
                final patient = _filteredPatients[index];
                return _buildPatientCard(patient, calculationProvider);
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Sign-in card for anonymous visitors / status banner for admins.
  Widget _buildAdminGate(DatabaseProvider databaseProvider) {
    // Local-only mode (no Supabase credentials): nothing to gate.
    if (!databaseProvider.cloudEnabled) return const SizedBox.shrink();

    if (databaseProvider.isAdmin) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
        child: Row(
          children: [
            const Icon(Icons.verified_user, size: 18, color: Colors.green),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Admin: ${databaseProvider.adminEmail ?? ''} — online records visible',
                style: const TextStyle(fontSize: 13, color: Colors.green),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      );
    }

    return Card(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.lock_outline, color: Colors.orange, size: 20),
                SizedBox(width: 8),
                Text(
                  'Admin sign-in required to read online records',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              'Saving stays open for everyone. Sign in to load records from '
              'the online database — without a session only this device\'s '
              'own records are shown.',
              style: TextStyle(fontSize: 12.5, color: Colors.grey[600]),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'Email',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _passwordController,
              obscureText: true,
              onSubmitted: (_) => _signIn(),
              decoration: const InputDecoration(
                labelText: 'Password',
                border: OutlineInputBorder(),
                isDense: true,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isSigningIn ? null : _signIn,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: _isSigningIn
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Text('Sign in'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPatientCard(PatientRecord patient, CalculationProvider calcProvider) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      elevation: 2,
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: Colors.green,
          child: Text(
            patient.name.isNotEmpty ? patient.name[0].toUpperCase() : '?',
            style: const TextStyle(color: Colors.white),
          ),
        ),
        title: Text(
          patient.name,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Patient #: ${patient.patientNumber}'),
            Text('Age: ${patient.age} | Weight: ${patient.weight}kg | Height: ${patient.height}cm'),
            Text('BMI: ${patient.bmi.toStringAsFixed(1)} (${patient.bmiStatus})'),
          ],
        ),
        trailing: PopupMenuButton<String>(
          onSelected: (value) {
            if (value == 'load') {
              _loadPatientToCalculator(patient, calcProvider);
            } else if (value == 'delete') {
              _deletePatient(patient.id, patient.name); // Now both are Strings
            }
          },
          itemBuilder: (BuildContext context) {
            return [
              const PopupMenuItem(
                value: 'load',
                child: Row(
                  children: [
                    Icon(Icons.edit, color: Colors.blue),
                    SizedBox(width: 8),
                    Text('Load to Calculator'),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'delete',
                child: Row(
                  children: [
                    Icon(Icons.delete, color: Colors.red),
                    SizedBox(width: 8),
                    Text('Delete'),
                  ],
                ),
              ),
            ];
          },
        ),
        onTap: () {
          _loadPatientToCalculator(patient, calcProvider);
        },
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }
}