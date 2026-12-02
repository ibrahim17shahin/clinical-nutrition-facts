import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/calculation_provider.dart';
import 'providers/database_provider.dart';
import 'screens/home_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Local storage (Hive) and the online Supabase database are both
  // initialised lazily by DatabaseProvider.init() — see providers/database_provider.dart.

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CalculationProvider()),
        ChangeNotifierProvider(
          create: (_) => DatabaseProvider()..init(),
        ),
      ],
      child: MaterialApp(
        title: 'Nutrition Calculator',
        theme: ThemeData(
          primarySwatch: Colors.green,
          visualDensity: VisualDensity.adaptivePlatformDensity,
          // Fallback chain: default Latin font, Noto Naskh Arabic for Arabic,
          // then platform color-emoji fonts so emoji always render.
          fontFamilyFallback: const <String>[
            'NotoNaskhArabic',
            'Apple Color Emoji',
            'Segoe UI Emoji',
            'Noto Color Emoji',
          ],
        ),
        home: const HomeScreen(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}