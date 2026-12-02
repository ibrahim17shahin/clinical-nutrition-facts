import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/calculation_provider.dart';
import 'custom_textfield.dart';
import 'input_card.dart';

/// Name / number / date / comments card.
///
/// Text changes are pushed into [CalculationProvider] via its typed setters,
/// so this widget only owns layout.
class PatientInfoCard extends StatelessWidget {
  const PatientInfoCard({
    super.key,
    required this.nameController,
    required this.patientNumberController,
    required this.dateController,
    required this.commentsController,
  });

  final TextEditingController nameController;
  final TextEditingController patientNumberController;
  final TextEditingController dateController;
  final TextEditingController commentsController;

  @override
  Widget build(BuildContext context) {
    final calc = Provider.of<CalculationProvider>(context, listen: false);

    return InputCard(
      title: 'Patient Information',
      children: [
        Row(
          children: [
            Expanded(
              child: CustomTextField(
                hintText: 'Patient Name',
                controller: nameController,
                onChanged: calc.setName,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: CustomTextField(
                hintText: 'Patient No',
                controller: patientNumberController,
                keyboardType: TextInputType.number,
                onChanged: calc.setPatientNumber,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: CustomTextField(
                hintText: 'Date',
                controller: dateController,
                onChanged: calc.setDate,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: CustomTextField(
                hintText: 'Comments',
                controller: commentsController,
                onChanged: calc.setComments,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
