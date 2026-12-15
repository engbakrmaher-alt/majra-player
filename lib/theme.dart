import 'package:flutter/material.dart';

/// Majra palette — deep space + neon violet / electric blue / cyan glow.
class C {
  static const bg = Color(0xFF070818);
  static const bg2 = Color(0xFF0E1030);
  static const surface = Color(0xFF14163A);
  static const surface2 = Color(0xFF1D2052);
  static const line = Color(0x1AFFFFFF);
  static const violet = Color(0xFF7C3AED);
  static const purple = Color(0xFFA855F7);
  static const blue = Color(0xFF3B6BFF);
  static const glow = Color(0xFF22D3EE);
  static const text = Color(0xFFF2F3FF);
  static const muted = Color(0xFF9A9CC4);
  static const red = Color(0xFFF43F5E);
}

const gPrimary = LinearGradient(colors: [C.violet, C.blue]);
const gNeon = LinearGradient(colors: [C.violet, C.purple, C.blue]);
const gVertical = LinearGradient(
  begin: Alignment.bottomCenter,
  end: Alignment.topCenter,
  colors: [C.violet, C.blue, C.glow],
);

/// Category tile gradients (like the mockups' colourful category cards).
const catGradients = <List<Color>>[
  [Color(0xFF4F46E5), Color(0xFF2563EB)], // videos
  [Color(0xFF9333EA), Color(0xFFC026D3)], // music
  [Color(0xFFE11D48), Color(0xFFF43F5E)], // favourites
  [Color(0xFF059669), Color(0xFF10B981)], // history
  [Color(0xFF0284C7), Color(0xFF22D3EE)], // folders
  [Color(0xFFEA580C), Color(0xFFF59E0B)], // links
];

/// Thumbnail art palettes for files without a captured frame.
const artPalettes = <List<Color>>[
  [Color(0xFF7C3AED), Color(0xFF3B6BFF)],
  [Color(0xFFDB2777), Color(0xFF7C3AED)],
  [Color(0xFF0EA5E9), Color(0xFF6366F1)],
  [Color(0xFFF97316), Color(0xFFDB2777)],
  [Color(0xFF10B981), Color(0xFF0EA5E9)],
  [Color(0xFF6366F1), Color(0xFF22D3EE)],
  [Color(0xFF9333EA), Color(0xFF1E3A8A)],
];

const brand = TextStyle(fontFamily: 'Poppins', fontWeight: FontWeight.w700, color: C.text);
const tsMuted = TextStyle(color: C.muted, fontSize: 13);
const tsTime = TextStyle(fontFamily: 'Poppins', color: C.muted, fontSize: 12, fontFeatures: [FontFeature.tabularFigures()]);

ThemeData buildTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: 'Tajawal',
    scaffoldBackgroundColor: C.bg,
    canvasColor: C.bg,
    colorScheme: const ColorScheme.dark(
      primary: C.violet,
      onPrimary: Colors.white,
      secondary: C.blue,
      tertiary: C.glow,
      surface: C.surface,
      onSurface: C.text,
      onSurfaceVariant: C.muted,
      surfaceContainerLowest: C.bg,
      surfaceContainerLow: C.surface,
      surfaceContainer: C.surface,
      surfaceContainerHigh: C.surface2,
      surfaceContainerHighest: C.surface2,
      outline: C.line,
      outlineVariant: C.line,
    ),
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      foregroundColor: C.text,
    ),
    iconTheme: const IconThemeData(color: C.text),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: C.surface,
      showDragHandle: true,
      dragHandleColor: C.muted,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: C.surface2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: const TextStyle(fontFamily: 'Tajawal', color: C.text, fontSize: 15),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.blue : C.surface2),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: C.purple,
      inactiveTrackColor: Color(0x24FFFFFF),
      thumbColor: Colors.white,
      overlayColor: Color(0x337C3AED),
      trackHeight: 4,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.surface2,
      contentTextStyle: const TextStyle(fontFamily: 'Tajawal', color: C.text, fontSize: 15),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: const DividerThemeData(color: C.line, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: C.glow),
  );
}
