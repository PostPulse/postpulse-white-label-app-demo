import 'package:flutter/material.dart';
import 'pages/home_page.dart';

void main() {
  runApp(const VibeStudio());
}

class VibeStudio extends StatelessWidget {
  const VibeStudio({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'VibeStudio',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F0F17),
        primaryColor: const Color(0xFFB066FE),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFB066FE),
          brightness: Brightness.dark,
          secondary: const Color(0xFFFF66C4),
        ),
        useMaterial3: true,
        fontFamily: 'Inter', // Assuming we might add Inter later
      ),
      home: const HomePage(),
    );
  }
}
