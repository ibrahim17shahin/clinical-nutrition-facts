import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/calculation_provider.dart';
import 'custom_textfield.dart';
import 'input_card.dart';

/// Weight / height / age card.
class MeasurementsCard extends StatelessWidget {
  const MeasurementsCard({
    super.key,
    required this.weightController,
    required this.heightController,
    required this.ageController,
  });

  final TextEditingController weightController;
  final TextEditingController heightController;
  final TextEditingController ageController;

  @override
  Widget build(BuildContext context) {
    final calc = Provider.of<CalculationProvider>(context, listen: false);

    return InputCard(
      title: 'Body Measurements',
      children: [
        Row(
          children: [
            Expanded(
              child: CustomTextField(
                hintText: 'Weight (kg)',
                controller: weightController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: calc.setWeight,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: CustomTextField(
                hintText: 'Height (cm)',
                controller: heightController,
                keyboardType:
                    const TextInputType.numberWithOptions(decimal: true),
                onChanged: calc.setHeight,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: CustomTextField(
                hintText: 'Age',
                controller: ageController,
                keyboardType: TextInputType.number,
                onChanged: calc.setAge,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
