import 'package:material_ui/material_ui.dart';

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
