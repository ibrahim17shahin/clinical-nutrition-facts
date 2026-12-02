import 'package:flutter/foundation.dart';
import 'package:hive_flutter/adapters.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';

abstract class StorageService {
  Future<void> init();
  Future<void> saveString(String key, String value);
  Future<String?> getString(String key);
  Future<void> saveList(String key, List<dynamic> list);
  Future<List<dynamic>> getList(String key);
  Future<void> remove(String key);
  Future<void> clear();
}

// Hive implementation (works on all platforms)
class HiveStorageService implements StorageService {
  static const String _patientsBox = 'patients_box';

  @override
  Future<void> init() async {
    if (!kIsWeb) {
      // Initialize Hive with path (not available on web)
      await Hive.initFlutter();
    }
    await Hive.openBox(_patientsBox);
  }

  @override
  Future<void> saveString(String key, String value) async {
    final box = Hive.box(_patientsBox);
    await box.put(key, value);
  }

  @override
  Future<String?> getString(String key) async {
    final box = Hive.box(_patientsBox);
    return box.get(key);
  }

  @override
  Future<void> saveList(String key, List<dynamic> list) async {
    final box = Hive.box(_patientsBox);
    await box.put(key, list);
  }

  @override
  Future<List<dynamic>> getList(String key) async {
    final box = Hive.box(_patientsBox);
    return box.get(key, defaultValue: []) as List<dynamic>;
  }

  @override
  Future<void> remove(String key) async {
    final box = Hive.box(_patientsBox);
    await box.delete(key);
  }

  @override
  Future<void> clear() async {
    final box = Hive.box(_patientsBox);
    await box.clear();
  }
}

// SharedPreferences implementation (fallback for web)
class SharedPrefsStorageService implements StorageService {
  late SharedPreferences _prefs;

  @override
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  @override
  Future<void> saveString(String key, String value) async {
    await _prefs.setString(key, value);
  }

  @override
  Future<String?> getString(String key) async {
    return _prefs.getString(key);
  }

  @override
  Future<void> saveList(String key, List<dynamic> list) async {
    final jsonList = list.map((item) => jsonEncode(item)).toList();
    await _prefs.setStringList(key, jsonList);
  }

  @override
  Future<List<dynamic>> getList(String key) async {
    final jsonList = _prefs.getStringList(key) ?? [];
    return jsonList.map((item) => jsonDecode(item)).toList();
  }

  @override
  Future<void> remove(String key) async {
    await _prefs.remove(key);
  }

  @override
  Future<void> clear() async {
    await _prefs.clear();
  }
}

// Factory to choose the right storage service
class StorageServiceFactory {
  static StorageService create() {
    if (kIsWeb) {
      // Use SharedPreferences for web
      return SharedPrefsStorageService();
    } else {
      // Use Hive for mobile and desktop
      return HiveStorageService();
    }
  }
}