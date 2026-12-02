// Smoke test for the Nutrition Facts app.
//
// It pumps the configuration card embedded in the main page with its
// provider. The full MyApp is deliberately not pumped here because it opens
// Hive and reaches platform channels (path_provider), which don't exist in
// widget tests.

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:nutritionfactsflutter1/providers/calculation_provider.dart';
import 'package:nutritionfactsflutter1/widgets/configuration_card.dart';

void main() {
  testWidgets('ConfigurationCard builds without errors', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<CalculationProvider>(
        create: (_) => CalculationProvider(),
        child: const MaterialApp(
          title: 'Nutrition Calculator',
          home: Scaffold(body: SingleChildScrollView(child: ConfigurationCard())),
        ),
      ),
    );

    // Let any post-frame work settle.
    await tester.pump();

    expect(find.byType(ConfigurationCard), findsOneWidget);
    expect(find.text('Configuration'), findsOneWidget);
    expect(find.text('Male'), findsOneWidget);
    expect(find.text('Female'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('selecting Female updates the provider', (
    WidgetTester tester,
  ) async {
    final provider = CalculationProvider();
    addTearDown(provider.dispose);

    await tester.pumpWidget(
      ChangeNotifierProvider<CalculationProvider>.value(
        value: provider,
        child: const MaterialApp(
          home: Scaffold(body: SingleChildScrollView(child: ConfigurationCard())),
        ),
      ),
    );
    await tester.pump();

    expect(provider.patient.gender, 'male');
    await tester.tap(find.text('Female'));
    await tester.pump();

    expect(provider.patient.gender, 'female');
  });
}
