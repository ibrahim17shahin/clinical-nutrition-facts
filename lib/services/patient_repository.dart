import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/patient_record.dart';
import 'storage_service.dart';

/// Persistence backend for patient records.
///
/// [save] and [delete] return `true` when the operation reached the online
/// database, and `false` when it was only buffered locally because the
/// device was offline.
abstract class PatientRepository {
  Future<List<PatientRecord>> fetchAll();
  Future<bool> save(PatientRecord record);
  Future<bool> delete(String id);
}

/// Local box (Hive on native, SharedPreferences on web).
///
/// Reads are tolerant: unparseable entries are skipped and counted in
/// [skippedEntries] instead of failing the whole load. Writes preserve any
/// entry they could not understand, so a bad record can never be silently
/// dropped by a later save.
class LocalPatientRepository implements PatientRepository {
  LocalPatientRepository(this._storage);

  final StorageService _storage;
  static const String _key = 'patients';

  /// Entries skipped by the last [fetchAll] because they could not be parsed.
  int skippedEntries = 0;

  @override
  Future<List<PatientRecord>> fetchAll() async {
    final raw = await _storage.getList(_key);
    final records = <PatientRecord>[];
    skippedEntries = 0;
    for (final entry in raw) {
      try {
        records.add(_asRecord(entry));
      } catch (e) {
        skippedEntries++;
        debugPrint('Skipping unreadable patient entry: $e');
      }
    }
    return records;
  }

  @override
  Future<bool> save(PatientRecord record) async {
    final raw = await _storage.getList(_key);
    final index = raw.indexWhere((entry) => _idOf(entry) == record.id);
    if (index >= 0) {
      raw[index] = record.toMap();
    } else {
      raw.insert(0, record.toMap());
    }
    await _storage.saveList(_key, raw);
    return true;
  }

  @override
  Future<bool> delete(String id) async {
    final raw = await _storage.getList(_key);
    raw.removeWhere((entry) => _idOf(entry) == id);
    await _storage.saveList(_key, raw);
    return true;
  }

  /// Overwrite the local mirror with the given (online) records.
  Future<void> replaceAll(List<PatientRecord> records) async {
    await _storage.saveList(_key, records.map((r) => r.toMap()).toList());
  }

  static PatientRecord _asRecord(dynamic entry) {
    if (entry is Map) {
      return PatientRecord.fromMap(Map<String, dynamic>.from(entry));
    }
    if (entry is String) {
      return PatientRecord.fromMap(
        Map<String, dynamic>.from(jsonDecode(entry) as Map),
      );
    }
    throw const FormatException('unsupported entry type');
  }

  static String? _idOf(dynamic entry) {
    try {
      if (entry is Map) return entry['id']?.toString();
      if (entry is String) {
        return (jsonDecode(entry) as Map)['id']?.toString();
      }
    } catch (_) {
      // Unreadable entry: never matches an id, and is preserved as-is.
    }
    return null;
  }
}

/// Supabase table `patients` — created by `supabase/setup.sql`.
class SupabasePatientRepository implements PatientRepository {
  static const String _table = 'patients';

  SupabaseClient get _db => Supabase.instance.client;

  static Map<String, dynamic> _toRow(PatientRecord r) => {
        'id': r.id,
        'name': r.name,
        'patient_number': r.patientNumber,
        'record_date': r.date,
        'comments': r.comments,
        'weight': r.weight,
        'height': r.height,
        'age': r.age,
        'gender': r.gender,
        'stress_factor': r.stressFactor,
        'activity_factor': r.activityFactor,
        'bmi': r.bmi,
        'bmi_status': r.bmiStatus,
        'ideal_body_weight': r.idealBodyWeight,
        'basal_energy_expenditure': r.basalEnergyExpenditure,
        'total_daily_requirements': r.totalDailyRequirements,
        'lean_body_mass': r.leanBodyMass,
        'fat_mass': r.fatMass,
        'fat_percentage': r.fatPercentage,
        'total_body_water': r.totalBodyWater,
        'bone_mass': r.boneMass,
        'fluid_needs': r.fluidNeeds,
        'protein_needs': r.proteinNeeds,
        'protein_calories': r.proteinCalories,
        'fat_needs': r.fatNeeds,
        'fat_calories': r.fatCalories,
        'carb_needs': r.carbNeeds,
        'carb_calories': r.carbCalories,
        'created_at': r.createdAt,
      };

  static PatientRecord _fromRow(Map<String, dynamic> row) {
    num n(String key) => (row[key] as num?) ?? 0;
    // Normalise to a local ISO string so list sorting by string works.
    final createdAt = row['created_at']?.toString();
    return PatientRecord(
      id: row['id']?.toString() ?? '',
      name: row['name']?.toString() ?? '',
      patientNumber: row['patient_number']?.toString() ?? '',
      date: row['record_date']?.toString() ?? '',
      comments: row['comments']?.toString() ?? '',
      weight: n('weight').toDouble(),
      height: n('height').toDouble(),
      age: n('age').toInt(),
      gender: row['gender']?.toString() ?? 'male',
      stressFactor: n('stress_factor').toDouble(),
      activityFactor: n('activity_factor').toDouble(),
      bmi: n('bmi').toDouble(),
      bmiStatus: row['bmi_status']?.toString() ?? '',
      idealBodyWeight: n('ideal_body_weight').toDouble(),
      basalEnergyExpenditure: n('basal_energy_expenditure').toDouble(),
      totalDailyRequirements: n('total_daily_requirements').toDouble(),
      leanBodyMass: n('lean_body_mass').toDouble(),
      fatMass: n('fat_mass').toDouble(),
      fatPercentage: n('fat_percentage').toDouble(),
      totalBodyWater: n('total_body_water').toDouble(),
      boneMass: n('bone_mass').toDouble(),
      fluidNeeds: n('fluid_needs').toDouble(),
      proteinNeeds: n('protein_needs').toDouble(),
      proteinCalories: n('protein_calories').toDouble(),
      fatNeeds: n('fat_needs').toDouble(),
      fatCalories: n('fat_calories').toDouble(),
      carbNeeds: n('carb_needs').toDouble(),
      carbCalories: n('carb_calories').toDouble(),
      createdAt: createdAt == null
          ? DateTime.now().toIso8601String()
          : DateTime.tryParse(createdAt)?.toLocal().toIso8601String() ??
              createdAt,
    );
  }

  @override
  Future<List<PatientRecord>> fetchAll() async {
    final rows = await _db
        .from(_table)
        .select()
        .order('created_at', ascending: false);
    return rows.map(_fromRow).toList();
  }

  @override
  Future<bool> save(PatientRecord record) async {
    // Not upsert(): PostgREST implements `Prefer: resolution=merge-duplicates`
    // as `INSERT … ON CONFLICT DO UPDATE`, and that statement is rejected by
    // RLS (42501) because it needs read access to the conflicting row —
    // reads are admin-only. Plain INSERT and UPDATE each pass on their own,
    // so do insert first and fall back to update when the key exists.
    try {
      await _db.from(_table).insert(_toRow(record));
    } on PostgrestException catch (e) {
      // 23505 = unique_violation, i.e. the row already exists.
      if (e.code != '23505') rethrow;
      await _db
          .from(_table)
          .update(_toRow(record))
          .eq('id', record.id);
    }
    return true;
  }

  @override
  Future<bool> delete(String id) async {
    await _db.from(_table).delete().eq('id', id);
    return true;
  }
}

/// Supabase is the source of truth; the local box mirrors it for offline
/// reads. Writes made while offline are buffered in `pending_ops` and
/// replayed automatically on the next successful [fetchAll].
///
/// **Reads are admin-only**: when [canReadRemote] is false (no signed-in
/// session), the remote database is never queried and the local cache is
/// served instead — uploads still run, because writing stays open.
class OfflineFirstRepository implements PatientRepository {
  OfflineFirstRepository({
    required this.remote,
    required this.cache,
    required StorageService storage,
    bool Function()? canReadRemote,
  })  : _storage = storage,
        _canReadRemote = canReadRemote ?? _hasAdminSession;

  final PatientRepository remote;
  final LocalPatientRepository cache;
  final StorageService _storage;
  final bool Function() _canReadRemote;

  static const String _pendingKey = 'pending_ops';

  /// True only while an admin session exists (Supabase Auth).
  static bool _hasAdminSession() {
    try {
      return Supabase.instance.client.auth.currentSession != null;
    } catch (_) {
      // Supabase not initialised (e.g. unit tests or local-only mode).
      return false;
    }
  }

  @override
  Future<List<PatientRecord>> fetchAll() async {
    try {
      // Writes are always allowed: replay anything buffered while offline.
      await _flushPending();

      if (!_canReadRemote()) {
        // No admin session: online reads are denied by RLS anyway —
        // serve the local cache without even making the request.
        return await cache.fetchAll();
      }

      final remoteRecords = await remote.fetchAll();

      // Records still queued (their upload failed) must stay visible.
      final merged = <String, PatientRecord>{
        for (final r in remoteRecords) r.id: r,
      };
      for (final op in await _loadPending()) {
        final upsert = _upsertOf(op);
        if (upsert != null) merged[upsert.id] = upsert;
      }

      final list = merged.values.toList();
      await cache.replaceAll(list);
      return list;
    } catch (e) {
      // Offline (or Supabase unreachable): serve the local cache.
      debugPrint('Supabase unreachable, serving local cache: $e');
      return cache.fetchAll();
    }
  }

  @override
  Future<bool> save(PatientRecord record) async {
    try {
      await remote.save(record);
      await cache.save(record);
      await _dropPendingFor(record.id);
      return true;
    } catch (e) {
      debugPrint('Supabase save failed, buffering locally: $e');
      await cache.save(record);
      await _enqueue({
        'op': 'upsert',
        'record': record.toMap(),
      });
      return false;
    }
  }

  @override
  Future<bool> delete(String id) async {
    try {
      await remote.delete(id);
      await cache.delete(id);
      await _dropPendingFor(id);
      return true;
    } catch (e) {
      debugPrint('Supabase delete failed, buffering locally: $e');
      await cache.delete(id);
      await _enqueue({
        'op': 'delete',
        'id': id,
      });
      return false;
    }
  }

  /// Upload buffered writes; stops at the first failure (assumed offline).
  Future<void> _flushPending() async {
    final ops = await _loadPending();
    if (ops.isEmpty) return;

    final remaining = <dynamic>[];
    var failed = false;
    for (final op in ops) {
      if (failed) {
        remaining.add(op);
        continue;
      }
      try {
        if (op is! Map) continue;
        final deleteId = _deleteIdOf(op);
        if (deleteId != null) {
          await remote.delete(deleteId);
          continue;
        }
        final upsert = _upsertOf(op);
        if (upsert != null) await remote.save(upsert);
      } catch (e) {
        debugPrint('Flushing pending operation failed: $e');
        remaining.add(op);
        failed = true;
      }
    }
    await _storage.saveList(_pendingKey, remaining);
  }

  Future<List<dynamic>> _loadPending() async {
    try {
      return await _storage.getList(_pendingKey);
    } catch (_) {
      return [];
    }
  }

  /// Queue an operation, replacing any older queued op for the same record.
  Future<void> _enqueue(Map<String, dynamic> op) async {
    final ops = await _loadPending();
    final id = op['op'] == 'delete'
        ? op['id']
        : (op['record'] is Map ? (op['record'] as Map)['id'] : null);
    ops.removeWhere((queued) => _opTargets(queued) == id);
    ops.add(op);
    await _storage.saveList(_pendingKey, ops);
  }

  Future<void> _dropPendingFor(String id) async {
    final ops = await _loadPending();
    final remaining = ops.where((op) => _opTargets(op) != id).toList();
    if (remaining.length != ops.length) {
      await _storage.saveList(_pendingKey, remaining);
    }
  }

  static String? _opTargets(dynamic op) {
    if (op is! Map) return null;
    if (op['op'] == 'delete') return op['id']?.toString();
    final record = op['record'];
    if (record is Map) return record['id']?.toString();
    return null;
  }

  static String? _deleteIdOf(dynamic op) {
    if (op is! Map || op['op'] != 'delete') return null;
    return op['id']?.toString();
  }

  static PatientRecord? _upsertOf(dynamic op) {
    if (op is! Map || op['op'] != 'upsert') return null;
    final record = op['record'];
    if (record is! Map) return null;
    try {
      return PatientRecord.fromMap(Map<String, dynamic>.from(record));
    } catch (e) {
      debugPrint('Dropping malformed pending record: $e');
      return null;
    }
  }
}
