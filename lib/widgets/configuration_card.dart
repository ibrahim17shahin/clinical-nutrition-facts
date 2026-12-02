import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../providers/calculation_provider.dart';

/// Gender / activity / stress settings, embedded directly in the main
/// calculator page — replaces the old standalone configuration screen.
///
/// Clean minimal light style: white rounded card, subtle border and shadow,
/// green accents, segmented controls and selectable option tiles.
class ConfigurationCard extends StatelessWidget {
  const ConfigurationCard({super.key});

  static final Map<double, String> _activityOptions = {
    1.2: 'Confined to bed',
    1.3: 'Out of bed',
  };

  static final Map<double, String> _stressOptions = {
    1.2: 'Sedentary (little or no exercise)\nMinor surgery',
    1.4: 'Lightly active (light exercise 1-3 days/week)\nInfection',
    1.5:
        'Moderately active (exercise 3-5 days/week)\n'
        'Major trauma, sepsis, burns up to 30% BSA',
    1.9: 'Very active (hard exercise 6-7 days/week)\nBurns over 30% BSA',
  };

  @override
  Widget build(BuildContext context) {
    final calc = Provider.of<CalculationProvider>(context);
    final patient = calc.patient;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey[200]!),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // -----------------------------------------------------------------
          // Header
          // -----------------------------------------------------------------
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.green[50],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.tune, size: 20, color: Colors.green[700]),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Configuration',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1F2937),
                    ),
                  ),
                  Text(
                    'Gender · Activity · Stress',
                    style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),

          // -----------------------------------------------------------------
          // Gender — segmented control
          // -----------------------------------------------------------------
          _sectionLabel('Gender'),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _segment(
                  label: 'Male',
                  icon: Icons.male,
                  selected: patient.gender == 'male',
                  onTap: () => calc.updateField('gender', 'male'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _segment(
                  label: 'Female',
                  icon: Icons.female,
                  selected: patient.gender == 'female',
                  onTap: () => calc.updateField('gender', 'female'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // -----------------------------------------------------------------
          // Activity level
          // -----------------------------------------------------------------
          _sectionLabel('Activity Level'),
          const SizedBox(height: 8),
          ..._activityOptions.entries.map(
            (entry) => _optionTile(
              title: entry.value,
              badge: entry.key.toStringAsFixed(1),
              selected: patient.activityFactor == entry.key,
              onTap: () => calc.updateField('activityFactor', entry.key),
            ),
          ),
          const SizedBox(height: 8),

          // -----------------------------------------------------------------
          // Stress factor
          // -----------------------------------------------------------------
          _sectionLabel('Stress Factor'),
          const SizedBox(height: 8),
          ..._stressOptions.entries.map(
            (entry) => _optionTile(
              title: entry.value.split('\n').first,
              description: entry.value.split('\n').skip(1).join('\n'),
              badge: entry.key.toStringAsFixed(1),
              selected: patient.stressFactor == entry.key,
              onTap: () => calc.updateField('stressFactor', entry.key),
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Text(
      text.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.8,
        color: Colors.grey[500],
      ),
    );
  }

  /// One half of the gender segmented control.
  Widget _segment({
    required String label,
    required IconData icon,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Material(
      color: selected ? Colors.green[50] : Colors.grey[50],
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? Colors.green : Colors.grey[300]!,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 18,
                color: selected ? Colors.green[700] : Colors.grey[500],
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Colors.green[800] : Colors.grey[700],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A selectable activity/stress row with a factor badge.
  Widget _optionTile({
    required String title,
    String? description,
    required String badge,
    required bool selected,
    required VoidCallback onTap,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? Colors.green[50] : Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? Colors.green : Colors.grey[300]!,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  selected
                      ? Icons.radio_button_checked
                      : Icons.radio_button_off,
                  size: 18,
                  color: selected ? Colors.green[700] : Colors.grey[400],
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight:
                              selected ? FontWeight.w700 : FontWeight.w500,
                          color: selected
                              ? Colors.green[800]
                              : Colors.grey[800],
                        ),
                      ),
                      if (description != null && description.isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          description,
                          style: TextStyle(
                            fontSize: 12,
                            height: 1.35,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: selected ? Colors.green[100] : Colors.grey[100],
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: selected ? Colors.green[800] : Colors.grey[600],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
