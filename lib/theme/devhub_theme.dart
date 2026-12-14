import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class DevHubColors {
  static const bg = Color(0xFF071329);
  static const panel = Color(0xFF102447);
  static const navy = Color(0xFF0B1633);
  static const burgundy = Color(0xFFA50044);
  static const royalBlue = Color(0xFF004D98);
  static const red = Color(0xFFE5253A);
  static const blue = Color(0xFF168BFF);
  static const purple = burgundy;
  static const cyan = blue;
  static const pink = red;
  static const muted = Color(0xFFAFBED7);
  static const warmWhite = Color(0xFFF5F1E8);
  static const glass = Color(0xB3102447);
}

class DevHubTheme {
  static ThemeData get light {
    final base = ThemeData.light(useMaterial3: true);
    return base.copyWith(
      brightness: Brightness.light,
      scaffoldBackgroundColor: const Color(0xFFF4F6FB),
      colorScheme: ColorScheme.fromSeed(
        seedColor: DevHubColors.burgundy,
        brightness: Brightness.light,
        surface: Colors.white,
      ),
      textTheme: GoogleFonts.spaceGroteskTextTheme(base.textTheme).apply(
        bodyColor: const Color(0xFF172033),
        displayColor: const Color(0xFF172033),
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Color(0xFF172033),
        centerTitle: false,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: const Color(0xFFE9EEF7),
        hintStyle: const TextStyle(color: Color(0xFF68758B)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: DevHubColors.royalBlue, width: 1.4),
        ),
      ),
      cardTheme: CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        indicatorColor: DevHubColors.royalBlue.withValues(alpha: .12),
        labelTextStyle: WidgetStateProperty.all(const TextStyle(color: Color(0xFF26334A))),
      ),
      dividerTheme: const DividerThemeData(color: Color(0xFFE1E6EF)),
    );
  }

  static ThemeData get dark {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      brightness: Brightness.dark,
      scaffoldBackgroundColor: DevHubColors.bg,
      colorScheme: const ColorScheme.dark(
        primary: DevHubColors.red,
        secondary: DevHubColors.blue,
        surface: DevHubColors.panel,
      ),
      textTheme: GoogleFonts.spaceGroteskTextTheme(base.textTheme).apply(
        bodyColor: DevHubColors.warmWhite,
        displayColor: DevHubColors.warmWhite,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        foregroundColor: DevHubColors.warmWhite,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: DevHubColors.panel,
        hintStyle: const TextStyle(color: DevHubColors.muted),
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: const BorderSide(color: DevHubColors.blue, width: 1.4),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: DevHubColors.navy,
        indicatorColor: DevHubColors.burgundy.withValues(alpha: .30),
        labelTextStyle: WidgetStateProperty.resolveWith((states) => TextStyle(
          fontSize: 11,
          fontWeight: states.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: states.contains(WidgetState.selected) ? DevHubColors.warmWhite : DevHubColors.muted,
        )),
      ),
    );
  }
}
