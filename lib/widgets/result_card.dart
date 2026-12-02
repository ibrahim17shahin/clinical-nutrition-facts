import 'package:flutter/material.dart';
import '../models/nutrition_result.dart';

class ResultCard extends StatelessWidget {
  final NutritionResult results;

  const ResultCard({Key? key, required this.results}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            const Text(
              'Nutrition Results',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.grey,
              ),
            ),
            const SizedBox(height: 16),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Labels Column
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildResultRow('Body Mass Index', ''),
                      _buildResultRow('Ideal Body Weight', 'kg'),
                      _buildResultRow('Basal Energy Expenditure', 'Kcal'),
                      _buildResultRow('Total Daily Requirements', 'Kcal'),
                      _buildResultRow('Lean Body Mass', 'kg'),
                      _buildResultRow('Total Fat Mass', 'kg'),
                      _buildResultRow('Total Body Water', 'litters'),
                      _buildResultRow('Bone Mass', 'kg'),
                      _buildResultRow('Fluids Needs', 'Litters'),
                      _buildResultRow('Protein Needs', 'gm'),
                      _buildResultRow('Protein Calories', 'Kcal'),
                      _buildResultRow('Fat Needs', 'gm'),
                      _buildResultRow('Fat Calories', 'Kcal'),
                      _buildResultRow('Carb Needs', 'gm'),
                      _buildResultRow('Carb Calories', 'Kcal'),
                    ],
                  ),
                  const SizedBox(width: 16),

                  // Values Column
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildResultValue('${results.bmi} ${results.bmiStatus}'),
                      _buildResultValue(results.idealBodyWeight.toString()),
                      _buildResultValue(results.basalEnergyExpenditure.toString()),
                      _buildResultValue(results.totalDailyRequirements.toString()),
                      _buildResultValue(results.leanBodyMass.toString()),
                      _buildResultValue('${results.fatMass}kg / ${results.fatPercentage}%'),
                      _buildResultValue(results.totalBodyWater.toString()),
                      _buildResultValue(results.boneMass.toString()),
                      _buildResultValue(results.fluidNeeds.toString()),
                      _buildResultValue(results.proteinNeeds.toString()),
                      _buildResultValue(results.proteinCalories.toString()),
                      _buildResultValue(results.fatNeeds.toString()),
                      _buildResultValue(results.fatCalories.toString()),
                      _buildResultValue(results.carbNeeds.toString()),
                      _buildResultValue(results.carbCalories.toString()),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultRow(String label, String unit) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 12,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildResultValue(String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Text(
        value,
        style: const TextStyle(
          fontSize: 12,
          color: Colors.grey,
        ),
      ),
    );
  }
}