// Tests for the persistence layer: tolerant local reads (the data-loss fix)
// and the Supabase-offline buffering queue.
//
// supabase_flutter is never initialised here — SupabasePatientRepository is
// not exercised; only the local box and the offline-first orchestration are,
// using fakes for the online side.

import 'package:flutter_test/flutter_test.dart';
import 'package:nutritionfactsflutter1/models/nutrition_result.dart';
import 'package:nutritionfactsflutter1/models/patient_model.dart';
import 'package:nutritionfactsflutter1/models/patient_record.dart';
import 'package:nutritionfactsflutter1/services/patient_repository.dart';
import 'package:nutritionfactsflutter1/services/storage_service.dart';

/// In-memory StorageService that mimics Hive: every read returns a copy, so
/// mutations of the returned list never leak into "disk" until saveList.
class InMemoryStorage implements StorageService {
  final Map<String, List<dynamic>> _data = {};

  @override
  Future<void> init() async {}

  @override
  Future<void> saveString(String key, String value) async {}

  @override
  Future<String?> getString(String key) async => null;

  @override
  Future<void> saveList(String key, List<dynamic> list) async {
    _data[key] = List<dynamic>.from(list);
  }

  @override
  Future<List<dynamic>> getList(String key) async =>
      List<dynamic>.from(_data[key] ?? const []);

  @override
  Future<void> remove(String key) async => _data.remove(key);

  @override
  Future<void> clear() async => _data.clear();
}

/// Online database stand-in with an on/off switch.
class FakeRemote implements PatientRepository {
  bool online = true;
  final Map<String, PatientRecord> rows = {};

  void _guard() {
    if (!online) throw Exception('network down');
  }

  @override
  Future<List<PatientRecord>> fetchAll() async {
    _guard();
    return rows.values.toList();
  }

  @override
  Future<bool> save(PatientRecord record) async {
    _guard();
    rows[record.id] = record;
    return true;
  }

  @override
  Future<bool> delete(String id) async {
    _guard();
    rows.remove(id);
    return true;
  }
}

PatientRecord record(String id, {String name = 'Patient'}) {
  return PatientRecord.fromInputs(
    id: id,
    patient: PatientModel(
      name: name,
      patientNumber: 'P-1',
      date: '1/1/2026',
      comments: '',
      weight: 70,
      height: 170,
      age: 30,
      gender: 'male',
      stressFactor: 1.2,
      activityFactor: 1.2,
    ),
    results: NutritionResult(
      bmi: 24.22,
      bmiStatus: 'Normal',
      idealBodyWeight: 65.94,
      basalEnergyExpenditure: 1676.83,
      totalDailyRequirements: 2446.2,
      leanBodyMass: 56.17,
      fatMass: 13.84,
      fatPercentage: 19.77,
      totalBodyWater: 41.49,
      boneMass: 10.5,
      fluidNeeds: 2500,
      proteinNeeds: 112,
      proteinCalories: 448,
      fatNeeds: 44.7,
      fatCalories: 402.3,
      carbNeeds: 149,
      carbCalories: 596,
    ),
    createdAt: '2026-01-01T10:00:00.000',
  );
}

void main() {
  group('LocalPatientRepository', () {
    test('unreadable entries are skipped and counted, good data survives',
        () async {
      final storage = InMemoryStorage();
      await storage.saveList('patients', [
        record('1').toMap(),
        'not json at all', // would previously wipe the whole list
        42, // unsupported type
        record('2').toMap(),
      ]);
      final repo = LocalPatientRepository(storage);

      final all = await repo.fetchAll();

      expect(all.map((r) => r.id), ['1', '2']);
      expect(repo.skippedEntries, 2);
    });

    test('a save never drops entries it could not parse', () async {
      final storage = InMemoryStorage();
      await storage.saveList('patients', [
        record('1').toMap(),
        'corrupt-but-maybe-valuable-entry',
      ]);
      final repo = LocalPatientRepository(storage);

      await repo.save(record('2'));

      final raw = await storage.getList('patients');
      expect(raw, hasLength(3));
      expect(raw, contains('corrupt-but-maybe-valuable-entry'));
    });

    test('save upserts by id instead of duplicating', () async {
      final repo = LocalPatientRepository(InMemoryStorage());

      await repo.save(record('1', name: 'Old'));
      await repo.save(record('1', name: 'New'));

      final all = await repo.fetchAll();
      expect(all, hasLength(1));
      expect(all.single.name, 'New');
    });

    test('delete removes only the matching record', () async {
      final repo = LocalPatientRepository(InMemoryStorage());
      await repo.save(record('1'));
      await repo.save(record('2'));

      await repo.delete('1');

      final all = await repo.fetchAll();
      expect(all.map((r) => r.id), ['2']);
    });
  });

  group('OfflineFirstRepository', () {
    late InMemoryStorage storage;
    late FakeRemote remote;
    late LocalPatientRepository cache;
    late OfflineFirstRepository repo;

    setUp(() {
      storage = InMemoryStorage();
      remote = FakeRemote();
      cache = LocalPatientRepository(storage);
      repo = OfflineFirstRepository(
        remote: remote,
        cache: cache,
        storage: storage,
        // Simulate a signed-in admin for the default test suite.
        canReadRemote: () => true,
      );
    });

    test('online save reaches the database and mirrors locally', () async {
      final synced = await repo.save(record('1'));

      expect(synced, isTrue);
      expect(remote.rows.keys, ['1']);
      expect((await cache.fetchAll()).map((r) => r.id), ['1']);
    });

    test('offline save is buffered and reported as not synced', () async {
      remote.online = false;

      final synced = await repo.save(record('1'));

      expect(synced, isFalse);
      expect(remote.rows, isEmpty);
      expect((await cache.fetchAll()).map((r) => r.id), ['1']);
      expect(await storage.getList('pending_ops'), hasLength(1));
    });

    test('buffered writes are replayed on the next successful load', () async {
      remote.online = false;
      await repo.save(record('1'));
      await repo.save(record('2'));

      remote.online = true; // back online
      final all = await repo.fetchAll();

      expect(all.map((r) => r.id).toSet(), {'1', '2'});
      expect(remote.rows.keys, containsAll(['1', '2']));
      expect(await storage.getList('pending_ops'), isEmpty);
    });

    test('offline delete is buffered and replayed later', () async {
      await repo.save(record('1'));
      await repo.save(record('2'));

      remote.online = false;
      final synced = await repo.delete('1');
      expect(synced, isFalse);

      remote.online = true;
      final all = await repo.fetchAll();

      expect(all.map((r) => r.id), ['2']);
      expect(remote.rows.keys, isNot(contains('1')));
      expect(await storage.getList('pending_ops'), isEmpty);
    });

    test('offline load falls back to the local cache', () async {
      await repo.save(record('1')); // online: mirrored to cache
      remote.online = false;

      final all = await repo.fetchAll();

      expect(all.map((r) => r.id), ['1']);
    });

    test('records still queued for upload stay visible after a load',
        () async {
      remote.online = false;
      await repo.save(record('1')); // buffered only

      // The flush fails (still offline) but the record must not disappear.
      final all = await repo.fetchAll();

      expect(all.map((r) => r.id), ['1']);
    });

    test('a newer offline edit replaces the queued version', () async {
      remote.online = false;
      await repo.save(record('1', name: 'First'));
      await repo.save(record('1', name: 'Second'));

      remote.online = true;
      final all = await repo.fetchAll();

      expect(remote.rows['1']!.name, 'Second');
      expect(all.single.name, 'Second');
    });

    test('without an admin session reads stay local but uploads still run',
        () async {
      final gated = OfflineFirstRepository(
        remote: remote,
        cache: cache,
        storage: storage,
        canReadRemote: () => false,
      );
      // A record another device already put on the server.
      remote.rows['server-row'] = record('server-row');

      remote.online = false;
      await gated.save(record('local-1')); // buffered while offline
      remote.online = true;

      final all = await gated.fetchAll();

      // Reads are admin-only: the server row must NOT become visible...
      expect(all.map((r) => r.id), ['local-1']);
      // ...but the buffered write must still have been uploaded.
      expect(remote.rows.keys, containsAll(['server-row', 'local-1']));
      expect(await storage.getList('pending_ops'), isEmpty);
    });

    test('default read gate is closed when Supabase is not initialised',
        () async {
      final defaultGated = OfflineFirstRepository(
        remote: remote,
        cache: cache,
        storage: storage,
      );
      remote.rows['server-row'] = record('server-row');

      // No session can exist (Supabase.instance throws in tests) → no crash,
      // no remote read, and an empty local cache yields an empty list.
      final all = await defaultGated.fetchAll();

      expect(all, isEmpty);
    });
  });
}
