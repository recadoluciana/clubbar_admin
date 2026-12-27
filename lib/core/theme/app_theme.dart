import 'package:flutter/material.dart';

import 'clubbar_colors.dart';

class AppTheme {
  static ThemeData get light {
    return ThemeData(
      useMaterial3: true,

      scaffoldBackgroundColor: Colors.white,

      colorScheme:
          ColorScheme.fromSeed(
            seedColor: ClubbarColors.ambar,
            brightness: Brightness.light,
          ).copyWith(
            primary: ClubbarColors.ambarEscuro,
            primaryContainer: ClubbarColors.ambarClaro,
            onPrimaryContainer: ClubbarColors.ambarEscuro,
          ),

      appBarTheme: const AppBarTheme(
        backgroundColor: ClubbarColors.ambar,
        foregroundColor: ClubbarColors.preto,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
      ),

      cardTheme: const CardThemeData(color: Colors.white, elevation: 2),

      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),

      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: ClubbarColors.ambar,
          foregroundColor: ClubbarColors.preto,
          textStyle: const TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: ClubbarColors.ambar,
          foregroundColor: ClubbarColors.preto,
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: ClubbarColors.ambar,
        foregroundColor: ClubbarColors.preto,
      ),
    );
  }

  static ThemeData get dark {
    return ThemeData.dark();
  }
}
