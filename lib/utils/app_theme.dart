import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_icons.dart';

class AppTheme {
  static const Color g900 = Color(0xFF0f2d1e);
  static const Color g800 = Color(0xFF1a3d2b);
  static const Color g700 = Color(0xFF2d6a4f);
  static const Color g600 = Color(0xFF3d8b67);
  static const Color g500 = Color(0xFF52b788);
  static const Color g400 = Color(0xFF74c69d);
  static const Color g300 = Color(0xFF95d5b2);
  static const Color g200 = Color(0xFFb7e4c7);
  static const Color g100 = Color(0xFFd8f3dc);
  static const Color g50 = Color(0xFFf0faf3);

  static const Color amber = Color(0xFFe9a23b);
  static const Color amberL = Color(0xFFfde68a);
  static const Color amberD = Color(0xFFb45309);
  static const Color red = Color(0xFFe07c6b);
  static const Color sky = Color(0xFF74c7ec);
  static const Color skyL = Color(0xFFe0f2fe);
  static const Color green = Color(0xFF34A853);


  static const Color cream = Color(0xFFfaf8f3);
  static const Color ink = Color(0xFF1a1a2e);
  static const Color mid = Color(0xFF4a5568);
  static const Color muted = Color(0xFF8a9bb0);
  static const Color faint = Color(0xFFe8ecf0);
  static const Color card = Colors.white;

  // Primary font helpers
  static TextStyle display(double size) => GoogleFonts.nunito(
        fontSize: size,
        fontWeight: FontWeight.w800,
        color: ink,
      );
  static TextStyle heading(double size) => GoogleFonts.nunito(
        fontSize: size,
        fontWeight: FontWeight.w700,
        color: g900,
      );
  static TextStyle body(double size, {Color? color}) => GoogleFonts.inter(
        fontSize: size,
        color: color ?? mid,
      );

  static ThemeData get theme => ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: g700,
          surface: cream,
        ),
        scaffoldBackgroundColor: cream,
        textTheme: GoogleFonts.interTextTheme().copyWith(
          displayLarge: GoogleFonts.nunito(
            fontSize: 44,
            fontWeight: FontWeight.w800,
            color: ink,
            letterSpacing: -0.5,
          ),
          displayMedium: GoogleFonts.nunito(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
          displaySmall: GoogleFonts.nunito(
            fontSize: 22,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
          headlineMedium: GoogleFonts.nunito(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: g900,
          ),
          bodyLarge: GoogleFonts.inter(
            fontSize: 15,
            color: ink,
          ),
          bodyMedium: GoogleFonts.inter(
            fontSize: 13,
            color: mid,
          ),
          bodySmall: GoogleFonts.inter(
            fontSize: 11,
            color: muted,
          ),
        ),
        cardTheme: CardThemeData(
          color: card,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
            side: BorderSide(color: g700.withValues(alpha: 0.08)),
          ),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.transparent,
          elevation: 0,
          foregroundColor: Colors.white,
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: g700,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle: GoogleFonts.nunito(
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      );
}

// Extension to support legacy withValues usage
extension ColorValues on Color {
  Color withValues({required double alpha}) => withOpacity(alpha);
}

class AppConstants {
  static const List<Map<String, dynamic>> sriLankaZones = [
    {
      'id': 'wet',
      'name': 'Wet Zone',
      'icon': AppIcons.zoneWet,
      'cities': 'Colombo, Galle, Kandy'
    },
    {
      'id': 'dry',
      'name': 'Dry Zone',
      'icon': AppIcons.zoneDry,
      'cities': 'Anuradhapura, Jaffna'
    },
    {
      'id': 'intermediate',
      'name': 'Intermediate Zone',
      'icon': AppIcons.zoneIntermediate,
      'cities': 'Kurunegala, Matale'
    },
    {
      'id': 'arid',
      'name': 'Arid Zone',
      'icon': AppIcons.zoneArid,
      'cities': 'Mannar, Hambantota'
    },
  ];
}
