import 'nutrition_result.dart';
import 'patient_model.dart';

/// A persisted patient record: demographic inputs plus the calculated
/// nutrition results that were current when the record was saved.
class PatientRecord {
  final String id;

  final String name;

  final String patientNumber;

  final String date;

  final String comments;

  final double weight;

  final double height;

  final int age;

  final String gender;

  final double stressFactor;

  final double activityFactor;

  final double bmi;

  final String bmiStatus;

  final double idealBodyWeight;

  final double basalEnergyExpenditure;

  final double totalDailyRequirements;

  final double leanBodyMass;

  final double fatMass;

  final double fatPercentage;

  final double totalBodyWater;

  final double boneMass;

  final double fluidNeeds;

  final double proteinNeeds;

  final double proteinCalories;

  final double fatNeeds;

  final double fatCalories;

  final double carbNeeds;

  final double carbCalories;

  final String createdAt;

  PatientRecord({
    required this.id,
    required this.name,
    required this.patientNumber,
    required this.date,
    required this.comments,
    required this.weight,
    required this.height,
    required this.age,
    required this.gender,
    required this.stressFactor,
    required this.activityFactor,
    required this.bmi,
    required this.bmiStatus,
    required this.idealBodyWeight,
    required this.basalEnergyExpenditure,
    required this.totalDailyRequirements,
    required this.leanBodyMass,
    required this.fatMass,
    required this.fatPercentage,
    required this.totalBodyWater,
    required this.boneMass,
    required this.fluidNeeds,
    required this.proteinNeeds,
    required this.proteinCalories,
    required this.fatNeeds,
    required this.fatCalories,
    required this.carbNeeds,
    required this.carbCalories,
    required this.createdAt,
  });

  /// Build a record from the calculator's inputs and results.
  factory PatientRecord.fromInputs({
    required String id,
    required PatientModel patient,
    required NutritionResult results,
    required String createdAt,
  }) {
    return PatientRecord(
      id: id,
      name: patient.name,
      patientNumber: patient.patientNumber,
      date: patient.date,
      comments: patient.comments,
      weight: patient.weight,
      height: patient.height,
      age: patient.age,
      gender: patient.gender,
      stressFactor: patient.stressFactor,
      activityFactor: patient.activityFactor,
      bmi: results.bmi,
      bmiStatus: results.bmiStatus,
      idealBodyWeight: results.idealBodyWeight,
      basalEnergyExpenditure: results.basalEnergyExpenditure,
      totalDailyRequirements: results.totalDailyRequirements,
      leanBodyMass: results.leanBodyMass,
      fatMass: results.fatMass,
      fatPercentage: results.fatPercentage,
      totalBodyWater: results.totalBodyWater,
      boneMass: results.boneMass,
      fluidNeeds: results.fluidNeeds,
      proteinNeeds: results.proteinNeeds,
      proteinCalories: results.proteinCalories,
      fatNeeds: results.fatNeeds,
      fatCalories: results.fatCalories,
      carbNeeds: results.carbNeeds,
      carbCalories: results.carbCalories,
      createdAt: createdAt,
    );
  }

  factory PatientRecord.fromMap(Map<String, dynamic> map) {
    return PatientRecord(
      id: map['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
      name: map['name'] ?? '',
      patientNumber: map['patientNumber'] ?? '',
      date: map['date'] ?? '',
      comments: map['comments'] ?? '',
      weight: (map['weight'] ?? 0.0).toDouble(),
      height: (map['height'] ?? 0.0).toDouble(),
      age: map['age'] ?? 0,
      gender: map['gender'] ?? 'male',
      stressFactor: (map['stressFactor'] ?? 1.2).toDouble(),
      activityFactor: (map['activityFactor'] ?? 1.2).toDouble(),
      bmi: (map['bmi'] ?? 0.0).toDouble(),
      bmiStatus: map['bmiStatus'] ?? '',
      idealBodyWeight: (map['idealBodyWeight'] ?? 0.0).toDouble(),
      basalEnergyExpenditure: (map['basalEnergyExpenditure'] ?? 0.0).toDouble(),
      totalDailyRequirements: (map['totalDailyRequirements'] ?? 0.0).toDouble(),
      leanBodyMass: (map['leanBodyMass'] ?? 0.0).toDouble(),
      fatMass: (map['fatMass'] ?? 0.0).toDouble(),
      fatPercentage: (map['fatPercentage'] ?? 0.0).toDouble(),
      totalBodyWater: (map['totalBodyWater'] ?? 0.0).toDouble(),
      boneMass: (map['boneMass'] ?? 0.0).toDouble(),
      fluidNeeds: (map['fluidNeeds'] ?? 0.0).toDouble(),
      proteinNeeds: (map['proteinNeeds'] ?? 0.0).toDouble(),
      proteinCalories: (map['proteinCalories'] ?? 0.0).toDouble(),
      fatNeeds: (map['fatNeeds'] ?? 0.0).toDouble(),
      fatCalories: (map['fatCalories'] ?? 0.0).toDouble(),
      carbNeeds: (map['carbNeeds'] ?? 0.0).toDouble(),
      carbCalories: (map['carbCalories'] ?? 0.0).toDouble(),
      createdAt: map['createdAt'] ?? DateTime.now().toIso8601String(),
    );
  }

  // Convert to a plain map for persistence / export.
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': name,
      'patientNumber': patientNumber,
      'date': date,
      'comments': comments,
      'weight': weight,
      'height': height,
      'age': age,
      'gender': gender,
      'stressFactor': stressFactor,
      'activityFactor': activityFactor,
      'bmi': bmi,
      'bmiStatus': bmiStatus,
      'idealBodyWeight': idealBodyWeight,
      'basalEnergyExpenditure': basalEnergyExpenditure,
      'totalDailyRequirements': totalDailyRequirements,
      'leanBodyMass': leanBodyMass,
      'fatMass': fatMass,
      'fatPercentage': fatPercentage,
      'totalBodyWater': totalBodyWater,
      'boneMass': boneMass,
      'fluidNeeds': fluidNeeds,
      'proteinNeeds': proteinNeeds,
      'proteinCalories': proteinCalories,
      'fatNeeds': fatNeeds,
      'fatCalories': fatCalories,
      'carbNeeds': carbNeeds,
      'carbCalories': carbCalories,
      'createdAt': createdAt,
    };
  }

  @override
  String toString() {
    return 'PatientRecord{id: $id, name: $name, patientNumber: $patientNumber, bmi: $bmi}';
  }
}