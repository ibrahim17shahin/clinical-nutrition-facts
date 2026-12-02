class NutritionResult {
  double bmi;
  String bmiStatus;
  double idealBodyWeight;
  double basalEnergyExpenditure;
  double totalDailyRequirements;
  double leanBodyMass;
  double fatMass;
  double fatPercentage;
  double totalBodyWater;
  double boneMass;
  double fluidNeeds;
  double proteinNeeds;
  double proteinCalories;
  double fatNeeds;
  double fatCalories;
  double carbNeeds;
  double carbCalories;

  NutritionResult({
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
  });
}