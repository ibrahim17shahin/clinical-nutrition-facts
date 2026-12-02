// Unit tests for the clinical formulas in CalculatorService.
//
// These are the core medical value of the app, so every metric family gets
// coverage: BMI (+ status boundaries), ideal body weight, BEE, TDR,
// body composition, fluid and macronutrient needs.

import 'package:flutter_test/flutter_test.dart';
import 'package:nutritionfactsflutter1/models/nutrition_result.dart';
import 'package:nutritionfactsflutter1/services/calculator_service.dart';

void main() {
  NutritionResult calc({
    required double weight,
    required double height,
    int age = 30,
    String gender = 'male',
    double stressFactor = 1.2,
    double activityFactor = 1.2,
  }) {
    return CalculatorService.calculateAllMetrics(
      weight: weight,
      height: height,
      age: age,
      gender: gender,
      stressFactor: stressFactor,
      activityFactor: activityFactor,
    );
  }

  group('BMI', () {
    test('70 kg at 170 cm → BMI 24.22 (Normal)', () {
      final r = calc(weight: 70, height: 170);
      expect(r.bmi, 24.22);
      expect(r.bmiStatus, 'Normal');
    });

    test('status boundaries', () {
      // height 100 cm makes heightInMeters == 1, so BMI == weight exactly.
      expect(calc(weight: 18.4, height: 100).bmiStatus, 'Under Weight');
      expect(calc(weight: 18.5, height: 100).bmiStatus, 'Normal');
      expect(calc(weight: 24.99, height: 100).bmiStatus, 'Normal');
      expect(calc(weight: 25, height: 100).bmiStatus, 'Over Weight');
      expect(calc(weight: 30, height: 100).bmiStatus, 'Obese I');
      expect(calc(weight: 35, height: 100).bmiStatus, 'Obese II');
      expect(calc(weight: 40, height: 100).bmiStatus, 'Obese III');
    });
  });

  group('Ideal body weight (Devine formula)', () {
    test('male 170 cm → 65.94 kg', () {
      expect(calc(weight: 70, height: 170).idealBodyWeight, 65.94);
    });

    test('female 170 cm → 61.44 kg', () {
      expect(
        calc(weight: 70, height: 170, gender: 'female').idealBodyWeight,
        61.44,
      );
    });
  });

  group('Basal energy expenditure (Harris-Benedict)', () {
    test('male 70 kg / 170 cm / 30 y → 1676.83 kcal', () {
      expect(calc(weight: 70, height: 170).basalEnergyExpenditure, 1676.83);
    });

    test('female 70 kg / 170 cm / 30 y → 1498.73 kcal', () {
      expect(
        calc(weight: 70, height: 170, gender: 'female').basalEnergyExpenditure,
        1498.73,
      );
    });
  });

  group('Total daily requirements', () {
    test('BEE × activity × stress', () {
      final r = calc(
        weight: 70,
        height: 170,
        activityFactor: 1.3,
        stressFactor: 1.4,
      );
      // 1676.83 × 1.3 × 1.4 = 3051.8306
      expect(r.totalDailyRequirements, 3051.83);
    });
  });

  group('Body composition', () {
    test('bone mass is 15% of body weight', () {
      expect(calc(weight: 70, height: 170).boneMass, 10.5);
    });

    test('total body water', () {
      expect(calc(weight: 70, height: 170).totalBodyWater, 41.49);
      expect(
        calc(weight: 70, height: 170, gender: 'female').totalBodyWater,
        33.34,
      );
    });

    test('fat percentage follows the selected gender formula', () {
      // Male: 1.20 × BMI + 0.23 × age − 16.2
      // BMI 24.2215 (unrounded), age 30 → 29.0658 + 6.9 − 16.2 = 19.7658
      expect(calc(weight: 70, height: 170).fatPercentage, 19.77);
      // Female: same but − 5.4 → 30.5658
      expect(
        calc(weight: 70, height: 170, gender: 'female').fatPercentage,
        30.57,
      );
    });

    test('fat mass equals fat percentage × weight / 100', () {
      final r = calc(weight: 70, height: 170);
      expect(r.fatMass, 13.84); // 19.7658% of 70 = 13.8360
    });
  });

  group('Fluid needs', () {
    test('1500 ml + 20 ml per kg above 20 kg', () {
      expect(calc(weight: 70, height: 170).fluidNeeds, 2500);
      expect(calc(weight: 20, height: 170).fluidNeeds, 1500);
      expect(calc(weight: 10, height: 170).fluidNeeds, 1300);
    });
  });

  group('Protein needs', () {
    test('activity 1.2 (bed rest) → midpoint of 1.2–2.0 g/kg', () {
      final r = calc(weight: 70, height: 170, activityFactor: 1.2);
      expect(r.proteinNeeds, 112.0); // 70 × 1.6
      expect(r.proteinCalories, 448.0); // × 4
    });

    test('activity 1.3 (out of bed) → midpoint of 0.8–1.0 g/kg', () {
      final r = calc(weight: 70, height: 170, activityFactor: 1.3);
      expect(r.proteinNeeds, 63.0); // 70 × 0.9
      expect(r.proteinCalories, 252.0);
    });
  });

  group('Macronutrient energy split', () {
    test('fat 22.5% + carbs 77.5% of the non-protein calories', () {
      final r = calc(
        weight: 70,
        height: 170,
        activityFactor: 1.3,
        stressFactor: 1.4,
      );
      final remaining = r.totalDailyRequirements - r.proteinCalories;

      expect(r.fatCalories, closeTo(remaining * 0.225, 0.01));
      expect(r.carbCalories, closeTo(remaining * 0.775, 0.01));
      expect(r.fatNeeds, closeTo(r.fatCalories / 9, 0.01));
      expect(r.carbNeeds, closeTo(r.carbCalories / 4, 0.01));
    });

    test('protein + fat + carb calories add up to total daily needs', () {
      final r = calc(
        weight: 70,
        height: 170,
        activityFactor: 1.3,
        stressFactor: 1.5,
      );
      final sum = r.proteinCalories + r.fatCalories + r.carbCalories;
      expect(sum, closeTo(r.totalDailyRequirements, 0.05));
    });
  });

  group('Rounding', () {
    test('every metric is rounded to two decimals', () {
      final r = calc(weight: 73.456, height: 171.23, age: 41);
      for (final value in [
        r.bmi,
        r.idealBodyWeight,
        r.basalEnergyExpenditure,
        r.totalDailyRequirements,
        r.leanBodyMass,
        r.fatMass,
        r.fatPercentage,
        r.totalBodyWater,
        r.boneMass,
        r.fluidNeeds,
        r.proteinNeeds,
        r.proteinCalories,
        r.fatNeeds,
        r.fatCalories,
        r.carbNeeds,
        r.carbCalories,
      ]) {
        expect(value, closeTo(double.parse(value.toStringAsFixed(2)), 0.001));
      }
    });
  });
}
