import 'package:flutter/material.dart';
import '../models/patient_model.dart';
import '../models/patient_record.dart';
import '../models/nutrition_result.dart';
import '../services/calculator_service.dart';

class CalculationProvider with ChangeNotifier {
  PatientModel _patient = PatientModel(
    name: '',
    patientNumber: '',
    date: '',
    comments: '',
    weight: 0,
    height: 0,
    age: 0,
    gender: 'male', // Default value
    stressFactor: 1.2, // Default value
    activityFactor: 1.2, // Default value
  );

  NutritionResult? _results;
  bool _isCalculated = false;

  PatientModel get patient => _patient;
  NutritionResult? get results => _results;
  bool get isCalculated => _isCalculated;

  /// Replace the working record (single notify at the end).
  void _set(PatientModel next) {
    _patient = next;
    notifyListeners();
  }

  // ---------------------------------------------------------------------
  // Typed field setters — compile-time safe, one notify per change.
  // ---------------------------------------------------------------------

  void setName(String value) => _set(_patient.copyWith(name: value));

  void setPatientNumber(String value) =>
      _set(_patient.copyWith(patientNumber: value));

  void setDate(String value) => _set(_patient.copyWith(date: value));

  void setComments(String value) => _set(_patient.copyWith(comments: value));

  void setWeight(String value) =>
      _set(_patient.copyWith(weight: double.tryParse(value) ?? 0));

  void setHeight(String value) =>
      _set(_patient.copyWith(height: double.tryParse(value) ?? 0));

  void setAge(String value) =>
      _set(_patient.copyWith(age: int.tryParse(value) ?? 0));

  void setGender(String value) => _set(_patient.copyWith(gender: value));

  void setStressFactor(double value) =>
      _set(_patient.copyWith(stressFactor: value));

  void setActivityFactor(double value) =>
      _set(_patient.copyWith(activityFactor: value));

  /// Load a stored record into the form. [date] overrides the record's own
  /// date (used to heal records saved before the date-sync fix).
  void loadPatient(PatientRecord record, {String? date}) {
    _set(
      _patient.copyWith(
        name: record.name,
        patientNumber: record.patientNumber,
        date: date ?? record.date,
        comments: record.comments,
        weight: record.weight,
        height: record.height,
        age: record.age,
        gender: record.gender,
        stressFactor: record.stressFactor,
        activityFactor: record.activityFactor,
      ),
    );
  }

  void calculateNutrition() {
    if (_patient.weight > 0 && _patient.height > 0 && _patient.age > 0) {
      _results = CalculatorService.calculateAllMetrics(
        weight: _patient.weight,
        height: _patient.height,
        age: _patient.age,
        gender: _patient.gender,
        stressFactor: _patient.stressFactor,
        activityFactor: _patient.activityFactor,
      );
      _isCalculated = true;
      notifyListeners();
    } else {
      throw Exception('Please enter weight, height, and age');
    }
  }

  void reset() {
    _patient = PatientModel(
      name: '',
      patientNumber: '',
      date: '',
      comments: '',
      weight: 0,
      height: 0,
      age: 0,
      gender: _patient.gender, // Keep configuration
      stressFactor: _patient.stressFactor, // Keep configuration
      activityFactor: _patient.activityFactor, // Keep configuration
    );
    _results = null;
    _isCalculated = false;
    notifyListeners();
  }
}

extension PatientModelExtension on PatientModel {
  PatientModel copyWith({
    String? name,
    String? patientNumber,
    String? date,
    String? comments,
    double? weight,
    double? height,
    int? age,
    String? gender,
    double? stressFactor,
    double? activityFactor,
  }) {
    return PatientModel(
      id: id,
      name: name ?? this.name,
      patientNumber: patientNumber ?? this.patientNumber,
      date: date ?? this.date,
      comments: comments ?? this.comments,
      weight: weight ?? this.weight,
      height: height ?? this.height,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      stressFactor: stressFactor ?? this.stressFactor,
      activityFactor: activityFactor ?? this.activityFactor,
    );
  }
}