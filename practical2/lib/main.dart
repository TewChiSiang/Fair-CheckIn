import 'package:flutter/material.dart';
import 'screens/home_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'State Initiative Fairs',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1E3A8A), // A sleek, deep modern blue
          primary: const Color(0xFF1E3A8A),
          secondary: const Color(0xFFF97316), // Energetic orange for highlights
          surface: const Color(0xFFF3F4F6),
        ),
        useMaterial3: true,
        fontFamily: 'Roboto', // Use a clean system font
      ),
      home: const HomeScreen(),
    );
  }
}