// The current Material UI package does not re-export all Flutter Material APIs.
// Keep the stable Flutter Material library until the migration is fully supported.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

class AminbookhouseApp extends StatelessWidget {
  const AminbookhouseApp({super.key});

  static const Color navy = Color(0xFF172B43);
  static const Color turquoise = Color(0xFF11A9B5);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Aminbookhouse',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: turquoise,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF7F8FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: navy,
          foregroundColor: Colors.white,
          centerTitle: false,
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
