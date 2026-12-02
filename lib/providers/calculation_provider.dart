import 'package:flutter/material.dart';
import '../models/patient_model.dart';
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

  void updateField(String field, dynamic value) {
    switch (field) {
      case 'name':
        _patient = _patient.copyWith(name: value);
        break;
      case 'patientNumber':
        _patient = _patient.copyWith(patientNumber: value);
        break;
      case 'date':
        _patient = _patient.copyWith(date: value);
        break;
      case 'comments':
        _patient = _patient.copyWith(comments: value);
        break;
      case 'weight':
        _patient = _patient.copyWith(weight: double.tryParse(value) ?? 0);
        break;
      case 'height':
        _patient = _patient.copyWith(height: double.tryParse(value) ?? 0);
        break;
      case 'age':
        _patient = _patient.copyWith(age: int.tryParse(value) ?? 0);
        break;
      case 'gender':
        _patient = _patient.copyWith(gender: value);
        break;
      case 'stressFactor':
        _patient = _patient.copyWith(stressFactor: value is double ? value : double.tryParse(value) ?? 1.2);
        break;
      case 'activityFactor':
        _patient = _patient.copyWith(activityFactor: value is double ? value : double.tryParse(value) ?? 1.2);
        break;
    }
    notifyListeners();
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