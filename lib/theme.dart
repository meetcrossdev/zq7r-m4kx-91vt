import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Sunrise colours (same as the website).
class NcColors {
  static const violet = Color(0xFF5B3FD6);
  static const violetSoft = Color(0xFFEFEAFF);
  static const deep = Color(0xFF16124A);
  static const indigo = Color(0xFF2C2A84);
  static const purple = Color(0xFF5A4FB0);
  static const sunrise = Color(0xFFE9A77A);
  static const gold = Color(0xFFFFCF8A);
  static const lavender = Color(0xFFDCD8FF);
  static const page = Color(0xFFEEF0FB);
  static const ink = Color(0xFF1C1A3A);
  static const muted = Color(0xFF6B6890);
  static const line = Color(0xFFE6E3F3);
  static const mp3 = Color(0xFFE08A3C);
}

const headerGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [NcColors.deep, NcColors.indigo, NcColors.purple, NcColors.sunrise],
  stops: [0, .55, .85, 1.25],
);

const lyricsGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [Color(0xFF2A2370), Color(0xFF1D1650), Color(0xFF120E2E)],
);

/// white status-bar icons on the dark headers
const lightStatusBar = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: NcColors.violet, surface: Colors.white);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: NcColors.page,
    appBarTheme: const AppBarTheme(
      backgroundColor: NcColors.indigo,
      foregroundColor: Colors.white,
      systemOverlayStyle: lightStatusBar,
      elevation: 0,
      titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: NcColors.violetSoft,
      iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? NcColors.violet : NcColors.muted)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? NcColors.violet : NcColors.muted)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: NcColors.violet,
      side: const BorderSide(color: NcColors.line),
      labelStyle: const TextStyle(fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
