import 'dart:async';

import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/supabase_config.dart';
import '../models/nutrition_result.dart';
import '../models/patient_model.dart';
import '../models/patient_record.dart';
import '../services/patient_repository.dart';
import '../services/storage_service.dart';

/// Patient CRUD state.
///
/// Persistence goes through [PatientRepository]:
///  * **Supabase** (online) when [SupabaseConfig.isConfigured],
///  * the local Hive/SharedPreferences box otherwise.
///
/// With Supabase configured, the online database is the source of truth and
/// the local box acts as an offline cache: reads fall back to it when the
/// device is offline, and writes made offline are buffered in `pending_ops`
/// and replayed automatically on the next successful load.
class DatabaseProvider with ChangeNotifier {
  final StorageService _storageService;
  late final PatientRepository _repository;

  List<PatientRecord> _patients = [];
  bool _isLoading = false;
  bool _isInitialized = false; // Prevents re-initialization
  bool _initStarted = false; // Guards against concurrent init() calls
  String? _initError; // Non-null when the last init() failed
  String? _loadError; // Non-null when stored data could not be fully read
  bool _cloudSynced = false; // Result of the last write
  static bool _cloudReady = false; // Supabase.initialize() ran at least once
  StreamSubscription<AuthState>? _authSub; // Admin session changes

  List<PatientRecord> get patients => _patients;
  bool get isLoading => _isLoading;
  bool get isInitialized => _isInitialized;
  String? get initError => _initError;

  /// Non-null when some stored records could not be read. The records that
  /// *could* be read are kept, and nothing is ever deleted because of this.
  String? get loadError => _loadError;

  /// True when Supabase credentials are present in [SupabaseConfig].
  bool get cloudEnabled => SupabaseConfig.isConfigured;

  /// True when the last write reached the online database (always true
  /// when [cloudEnabled] is false, i.e. local-only mode).
  bool get cloudSynced => _cloudSynced;

  DatabaseProvider() : _storageService = StorageServiceFactory.create() {
    final cache = LocalPatientRepository(_storageService);
    _repository = SupabaseConfig.isConfigured
        ? OfflineFirstRepository(
            remote: SupabasePatientRepository(),
            cache: cache,
            storage: _storageService,
          )
        : cache;
  }

  /// Initialize storage (and Supabase when configured), then load records.
  ///
  /// Never throws: `main.dart` fires this without awaiting it, and an unhandled
  /// async exception would otherwise crash the app. Failures are reported via
  /// [initError] so the UI can show a retry instead of spinning forever.
  Future<void> init() async {
    if (_isInitialized || _initStarted) return; // No double initialization

    _initStarted = true;
    _isLoading = true;
    notifyListeners();

    try {
      await _storageService.init();
      await _initCloud();
      await loadAllPatients();
      _isInitialized = true;
      _initError = null;
    } catch (e, stackTrace) {
      _isInitialized = false;
      _initStarted = false; // Allow the Retry button to run init() again
      _initError = '$e';
      debugPrint('DatabaseProvider initialization failed: $e\n$stackTrace');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Cloud is optional: a failure keeps the app running from the local box.
  Future<void> _initCloud() async {
    if (!SupabaseConfig.isConfigured || _cloudReady) return;
    try {
      await Supabase.initialize(
        url: SupabaseConfig.url,
        anonKey: SupabaseConfig.anonKey,
      );
      _cloudReady = true;
      // Rebuild the UI whenever an admin signs in or out.
      _authSub ??=
          Supabase.instance.client.auth.onAuthStateChange.listen((_) {
        notifyListeners();
      });
    } catch (e) {
      debugPrint('Supabase initialisation failed, staying local for now: $e');
    }
  }

  // ---------------------------------------------------------------------
  // Admin authentication — reading the online database requires a session.
  // ---------------------------------------------------------------------

  /// True while an admin session exists (cloud reads are gated on this).
  bool get isAdmin {
    if (!cloudEnabled || !_cloudReady) return false;
    try {
      return Supabase.instance.client.auth.currentSession != null;
    } catch (_) {
      return false;
    }
  }

  /// Signed-in admin's email, or null.
  String? get adminEmail {
    if (!isAdmin) return null;
    return Supabase.instance.client.auth.currentUser?.email;
  }

  Future<void> signIn(String email, String password) async {
    if (!cloudEnabled) {
      throw Exception('Cloud database is not configured.');
    }
    if (email.trim().isEmpty || password.isEmpty) {
      throw Exception('Enter email and password.');
    }
    final response = await Supabase.instance.client.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
    if (response.session == null) {
      throw Exception('Sign-in failed.');
    }
  }

  Future<void> signOut() async {
    if (!cloudEnabled) return;
    try {
      await Supabase.instance.client.auth.signOut();
    } catch (e) {
      // Signing out locally is enough — a stale token is refreshed or
      // discarded by the client on the next call.
      debugPrint('Sign-out warning: $e');
    }
  }

  @override
  void dispose() {
    _authSub?.cancel();
    super.dispose();
  }

  // CREATE - Insert new patient record
  Future<String> insertPatient(PatientModel patient, NutritionResult results) async {
    final newRecord = PatientRecord.fromInputs(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      patient: patient,
      results: results,
      createdAt: DateTime.now().toIso8601String(),
    );

    try {
      _cloudSynced = await _repository.save(newRecord);
      _patients.insert(0, newRecord); // Newest first
      notifyListeners();
      return newRecord.id;
    } catch (e) {
      throw Exception('Failed to save patient: $e');
    }
  }

  // READ - Load all patients (online first, local cache as fallback)
  Future<void> loadAllPatients() async {
    _isLoading = true;
    notifyListeners();

    try {
      final loaded = await _repository.fetchAll();

      // Sort by creation date (newest first)
      loaded.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      _patients = loaded;
      _loadError = null;
    } catch (e) {
      // Never replace existing data with an empty list on failure —
      // otherwise the next save would overwrite the store with nothing.
      _loadError = 'Could not read stored patients: $e';
      debugPrint(_loadError!);
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // READ - Search patients by name or patient number
  List<PatientRecord> searchPatients(String query) {
    if (query.isEmpty) return _patients;

    final lowercaseQuery = query.toLowerCase();
    return _patients.where((patient) {
      return patient.name.toLowerCase().contains(lowercaseQuery) ||
          patient.patientNumber.toLowerCase().contains(lowercaseQuery);
    }).toList();
  }

  // READ - Get patient by patient number
  PatientRecord? getPatientByNumber(String patientNumber) {
    for (final patient in _patients) {
      if (patient.patientNumber == patientNumber) return patient;
    }
    return null;
  }

  // UPDATE - Update patient record
  Future<void> updatePatient(PatientRecord updatedPatient) async {
    try {
      _cloudSynced = await _repository.save(updatedPatient);
      final index = _patients.indexWhere((p) => p.id == updatedPatient.id);
      if (index != -1) {
        _patients[index] = updatedPatient;
      }
      notifyListeners();
    } catch (e) {
      throw Exception('Failed to update patient: $e');
    }
  }

  // DELETE - Delete patient by ID
  Future<void> deletePatient(String id) async {
    try {
      _cloudSynced = await _repository.delete(id);
      _patients.removeWhere((patient) => patient.id == id);
      notifyListeners();
    } catch (e) {
      throw Exception('Failed to delete patient: $e');
    }
  }

  // DELETE - Delete patient by patient number
  Future<void> deletePatientByNumber(String patientNumber) async {
    final target = getPatientByNumber(patientNumber);
    if (target == null) return;
    await deletePatient(target.id);
  }
}
