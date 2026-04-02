import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'presentation/screens/splash_screen.dart';
import 'core/services/location_service.dart';

// Global SharedPreferences instance exposed via Riverpod
final sharedPreferencesProvider = Provider<SharedPreferences>((ref) {
  throw UnimplementedError('SharedPreferences is not initialized');
});

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize SharedPreferences
  final prefs = await SharedPreferences.getInstance();

  // Initialize tracking service for background location updates
  await initializeTrackingService();

  runApp(
    ProviderScope(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
      ],
      child: const QuickBlushPartnerApp(),
    ),
  );
}

class QuickBlushPartnerApp extends StatelessWidget {
  const QuickBlushPartnerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Quick Blush Partner',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.pinkAccent),
        useMaterial3: true,
        fontFamily: 'Inter', // Applying modern default font if added to pubspec
      ),
      home: const SplashScreen(),
    );
  }
}
