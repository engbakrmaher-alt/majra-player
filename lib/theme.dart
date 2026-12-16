import 'package:flutter/material.dart';

/// Majra palette — clean white + fresh green (light design).
class C {
  static const bg = Color(0xFFF3F8F4);
  static const bg2 = Color(0xFFEAF3EC);
  static const surface = Color(0xFFFFFFFF);
  static const surface2 = Color(0xFFF0F6F1);
  static const line = Color(0xFFE1EAE3);
  static const green = Color(0xFF18A34A);
  static const greenDeep = Color(0xFF0E7A36);
  static const greenLight = Color(0xFF43C866);
  static const mint = Color(0xFFDDF4E3);
  static const cyan = Color(0xFF2BB673);
  static const blue = Color(0xFF2F80ED);
  static const purple = Color(0xFF8B5CF6);
  static const pink = Color(0xFFEC4899);
  static const red = Color(0xFFE5484D);
  static const amber = Color(0xFFF5A524);
  static const teal = Color(0xFF14B8A6);
  static const text = Color(0xFF16211A);
  static const text2 = Color(0xFF3A473E);
  static const muted = Color(0xFF6E7C72);
  static const icon = Color(0xFF2A352D);
}

const gGreen = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.greenLight, C.green, C.greenDeep]);
const gGreenH = LinearGradient(colors: [C.greenDeep, C.green, C.greenLight]);

const softShadow = [BoxShadow(color: Color(0x14204A2C), blurRadius: 18, offset: Offset(0, 6))];
const cardShadow = [BoxShadow(color: Color(0x1A204A2C), blurRadius: 14, offset: Offset(0, 4))];
List<BoxShadow> greenGlow([double a = .35]) => [BoxShadow(color: C.green.withValues(alpha: a), blurRadius: 16, offset: const Offset(0, 6))];

const artPalettes = <List<Color>>[
  [Color(0xFF43C866), Color(0xFF0E7A36)],
  [Color(0xFF34D399), Color(0xFF0F766E)],
  [Color(0xFF86EFAC), Color(0xFF16A34A)],
  [Color(0xFF4ADE80), Color(0xFF166534)],
  [Color(0xFF2DD4BF), Color(0xFF15803D)],
  [Color(0xFFA3E635), Color(0xFF15803D)],
];

const tsMuted = TextStyle(color: C.muted, fontSize: 13);
const tsTime = TextStyle(fontFamily: 'Poppins', color: C.text2, fontSize: 13, fontFeatures: [FontFeature.tabularFigures()]);

TextStyle brand(double size, {FontWeight w = FontWeight.w700, Color color = C.text}) =>
    TextStyle(fontFamily: 'Poppins', fontWeight: w, fontSize: size, color: color, height: 1.15);

ThemeData buildTheme(bool arabic) {
  final family = arabic ? 'Tajawal' : 'Poppins';
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.light,
    fontFamily: family,
    fontFamilyFallback: const ['Tajawal', 'Poppins'],
    scaffoldBackgroundColor: C.bg,
    canvasColor: C.bg,
    colorScheme: const ColorScheme.light(
      primary: C.green,
      onPrimary: Colors.white,
      secondary: C.greenDeep,
      tertiary: C.teal,
      surface: C.surface,
      onSurface: C.text,
      onSurfaceVariant: C.muted,
      surfaceContainerLowest: Colors.white,
      surfaceContainerLow: C.surface2,
      surfaceContainer: C.surface2,
      surfaceContainerHigh: C.bg2,
      surfaceContainerHighest: C.bg2,
      outline: C.line,
      outlineVariant: C.line,
    ),
    appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0, foregroundColor: C.text),
    iconTheme: const IconThemeData(color: C.icon),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: C.surface,
      showDragHandle: true,
      dragHandleColor: C.line,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    drawerTheme: const DrawerThemeData(backgroundColor: C.surface),
    popupMenuTheme: PopupMenuThemeData(
      color: C.surface,
      elevation: 6,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: TextStyle(fontFamily: family, color: C.text, fontSize: 15),
    ),
    dialogTheme: DialogThemeData(backgroundColor: C.surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.green : const Color(0xFFD3DDD6)),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: C.green,
      inactiveTrackColor: Color(0xFFDCE5DE),
      thumbColor: Colors.white,
      overlayColor: Color(0x2218A34A),
      trackHeight: 4,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.text,
      contentTextStyle: TextStyle(fontFamily: family, color: Colors.white, fontSize: 15),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: const DividerThemeData(color: C.line, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: C.green),
    textSelectionTheme: const TextSelectionThemeData(cursorColor: C.green, selectionColor: C.mint, selectionHandleColor: C.green),
    listTileTheme: const ListTileThemeData(iconColor: C.icon),
  );
}
