import 'package:material_ui/material_ui.dart';

import '../features/home/home_screen.dart';

class EShokAbarrotesApp extends StatelessWidget {
  const EShokAbarrotesApp({super.key});

  static const brand = Color(0xFF6C4AB6);

  @override
  Widget build(BuildContext context) {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: brand,
      brightness: Brightness.light,
    );

    return MaterialApp(
      title: 'eShokAbarrotes',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF8F7FA),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFFF8F7FA),
          surfaceTintColor: Colors.transparent,
          centerTitle: false,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: const BorderSide(color: Color(0xFFECE8F2)),
          ),
        ),
      ),
      home: const HomeScreen(),
    );
  }
}
