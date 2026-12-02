import '../models/nutrition_result.dart';

class CalculatorService {
  static NutritionResult calculateAllMetrics({
    required double weight,
    required double height,
    required int age,
    required String gender,
    required double stressFactor,
    required double activityFactor,
  }) {
    // BMI Calculation
    double heightInMeters = height / 100;
    double bmi = weight / (heightInMeters * heightInMeters);
    String bmiStatus = _getBmiStatus(bmi);

    // Ideal Body Weight
    double idealBodyWeight = _calculateIdealBodyWeight(height, gender);

    // Basal Energy Expenditure
    double bee = _calculateBEE(weight, height, age, gender);

    // Total Daily Requirements
    double tdr = bee * activityFactor * stressFactor;

    // Body Composition
    double leanBodyMass = _calculateLeanBodyMass(weight, bmi, gender);
    Map<String, double> fatData = _calculateFatMass(weight, bmi, age, gender);
    double totalBodyWater = _calculateTotalBodyWater(weight, height, age, gender);
    double boneMass = _calculateBoneMass(weight);

    // Nutrition Needs
    double fluidNeeds = _calculateFluidNeeds(weight);
    Map<String, double> proteinData = _calculateProteinNeeds(weight, activityFactor);
    Map<String, double> fatData2 = _calculateFatNeeds(tdr, proteinData['calories']!);
    Map<String, double> carbData = _calculateCarbNeeds(tdr, proteinData['calories']!);

    return NutritionResult(
      bmi: double.parse(bmi.toStringAsFixed(2)),
      bmiStatus: bmiStatus,
      idealBodyWeight: double.parse(idealBodyWeight.toStringAsFixed(2)),
      basalEnergyExpenditure: double.parse(bee.toStringAsFixed(2)),
      totalDailyRequirements: double.parse(tdr.toStringAsFixed(2)),
      leanBodyMass: double.parse(leanBodyMass.toStringAsFixed(2)),
      fatMass: double.parse(fatData['mass']!.toStringAsFixed(2)),
      fatPercentage: double.parse(fatData['percentage']!.toStringAsFixed(2)),
      totalBodyWater: double.parse(totalBodyWater.toStringAsFixed(2)),
      boneMass: double.parse(boneMass.toStringAsFixed(2)),
      fluidNeeds: double.parse(fluidNeeds.toStringAsFixed(2)),
      proteinNeeds: double.parse(proteinData['needs']!.toStringAsFixed(2)),
      proteinCalories: double.parse(proteinData['calories']!.toStringAsFixed(2)),
      fatNeeds: double.parse(fatData2['needs']!.toStringAsFixed(2)),
      fatCalories: double.parse(fatData2['calories']!.toStringAsFixed(2)),
      carbNeeds: double.parse(carbData['needs']!.toStringAsFixed(2)),
      carbCalories: double.parse(carbData['calories']!.toStringAsFixed(2)),
    );
  }

  static String _getBmiStatus(double bmi) {
    if (bmi < 18.5) return "Under Weight";
    if (bmi < 25) return "Normal";
    if (bmi < 30) return "Over Weight";
    if (bmi < 35) return "Obese I";
    if (bmi < 40) return "Obese II";
    return "Obese III";
  }

  static double _calculateIdealBodyWeight(double height, String gender) {
    double heightInInches = height / 2.54;
    if (gender == "male") {
      return 50 + (2.3 * (heightInInches - 60));
    } else {
      return 45.5 + (2.3 * (heightInInches - 60));
    }
  }

  static double _calculateBEE(double weight, double height, int age, String gender) {
    if (gender == "male") {
      return 66.47 + (13.75 * weight) + (5.003 * height) - (6.755 * age);
    } else {
      return 655.1 + (9.563 * weight) + (1.85 * height) - (4.676 * age);
    }
  }

  static double _calculateLeanBodyMass(double weight, double bmi, String gender) {
    if (gender == "male") {
      return (9270 * weight) / (6680 + (216 * bmi));
    } else {
      return (9270 * weight) / (8780 + (244 * bmi));
    }
  }

  static Map<String, double> _calculateFatMass(double weight, double bmi, int age, String gender) {
    double bfp;
    if (gender == "male") {
      bfp = 1.20 * bmi + 0.23 * age - 16.2;
    } else {
      bfp = 1.20 * bmi + 0.23 * age - 5.4;
    }
    double fatMass = bfp / 100 * weight;
    return {'mass': fatMass, 'percentage': bfp};
  }

  static double _calculateTotalBodyWater(double weight, double height, int age, String gender) {
    if (gender == "male") {
      return 2.447 - 0.09156 * age + 0.1074 * height + 0.3362 * weight;
    } else {
      return -2.097 + 0.1069 * height + 0.2466 * weight;
    }
  }

  static double _calculateBoneMass(double weight) {
    return (weight * 2.2 * 0.15) / 2.2;
  }

  static double _calculateFluidNeeds(double weight) {
    double a = weight - 20;
    return 1500 + (a * 20);
  }

  static Map<String, double> _calculateProteinNeeds(double weight, double activityFactor) {
    double needs, calories;
    if (activityFactor == 1.2) {
      double a = weight * 1.2;
      double b = weight * 2;
      needs = (a + b) / 2;
    } else {
      double c = weight * 0.8;
      double d = weight * 1;
      needs = (c + d) / 2;
    }
    calories = needs * 4;
    return {'needs': needs, 'calories': calories};
  }

  static Map<String, double> _calculateFatNeeds(double tdr, double proteinCalories) {
    double remainingCalories = tdr - proteinCalories;
    double fatCalories = remainingCalories * 0.225;
    double fatNeeds = fatCalories / 9;
    return {'needs': fatNeeds, 'calories': fatCalories};
  }

  static Map<String, double> _calculateCarbNeeds(double tdr, double proteinCalories) {
    double remainingCalories = tdr - proteinCalories;
    double carbCalories = remainingCalories * 0.775;
    double carbNeeds = carbCalories / 4;
    return {'needs': carbNeeds, 'calories': carbCalories};
  }
}