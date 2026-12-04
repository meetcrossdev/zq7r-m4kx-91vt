import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Colours taken from the app icon: royal blue, deep navy and the gold of the light.
class NcColors {
  static const blue = Color(0xFF0057ED); // main colour (buttons, selected tab, highlights)
  static const blueSoft = Color(0xFFE5EEFE);
  static const deep = Color(0xFF0A1F66); // darkest navy
  static const navy = Color(0xFF0B3BB8);
  static const blueMid = Color(0xFF2F6FF2);
  static const glow = Color(0xFFFFC56B); // faint gold light in the header corner
  static const gold = Color(0xFFFFCF7A);
  static const sky = Color(0xFFCFDFFF); // light text on dark blue
  static const page = Color(0xFFEEF3FC);
  static const ink = Color(0xFF0F1E3D);
  static const muted = Color(0xFF5B6A8C);
  static const line = Color(0xFFE1E8F5);
  static const mp3 = Color(0xFFE08A3C);
  static const lyricsTop = Color(0xFF0B2F8F);
  static const lyricsBg = Color(0xFF081F63);

  // Older names, now pointing to the blues (used by some screens).
  static const violet = blue;
  static const violetSoft = blueSoft;
  static const indigo = navy;
  static const purple = blueMid;
  static const lavender = sky;
  static const sunrise = glow;
}

const headerGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [NcColors.deep, NcColors.navy, NcColors.blue, NcColors.glow],
  stops: [0, .5, .88, 1.35],
);

const lyricsGradient = LinearGradient(
  begin: Alignment.topCenter,
  end: Alignment.bottomCenter,
  colors: [NcColors.lyricsTop, NcColors.lyricsBg, Color(0xFF051235)],
);

/// white status-bar icons on the dark headers
const lightStatusBar = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
);

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(seedColor: NcColors.blue, primary: NcColors.blue, surface: Colors.white);
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: NcColors.page,
    appBarTheme: const AppBarTheme(
      backgroundColor: NcColors.navy,
      foregroundColor: Colors.white,
      systemOverlayStyle: lightStatusBar,
      elevation: 0,
      titleTextStyle: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: Colors.white),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Colors.white,
      indicatorColor: NcColors.blueSoft,
      iconTheme: WidgetStateProperty.resolveWith(
          (s) => IconThemeData(color: s.contains(WidgetState.selected) ? NcColors.blue : NcColors.muted)),
      labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
          fontSize: 12,
          fontWeight: s.contains(WidgetState.selected) ? FontWeight.w700 : FontWeight.w500,
          color: s.contains(WidgetState.selected) ? NcColors.blue : NcColors.muted)),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: Colors.white,
      selectedColor: NcColors.blue,
      side: const BorderSide(color: NcColors.line),
      labelStyle: const TextStyle(fontWeight: FontWeight.w600),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}
