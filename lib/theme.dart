import 'package:flutter/material.dart';

/// Majra palette — deep navy night, glowing orange + cyan waves (Nova design).
class C {
  static const bg = Color(0xFF080C18);
  static const bg2 = Color(0xFF0D1324);
  static const surface = Color(0xFF131B2E);
  static const surface2 = Color(0xFF1A2440);
  static const line = Color(0x1FFFFFFF);
  static const orange = Color(0xFFFF7A1A);
  static const orangeDeep = Color(0xFFFF4D00);
  static const amber = Color(0xFFFFB13B);
  static const cyan = Color(0xFF22D3EE);
  static const blue = Color(0xFF2F8BFF);
  static const purple = Color(0xFF8B5CF6);
  static const pink = Color(0xFFEC4899);
  static const red = Color(0xFFFF3B5C);
  static const teal = Color(0xFF14B8A6);
  static const text = Color(0xFFF5F7FF);
  static const muted = Color(0xFF9AA3B8);
}

const gOrange = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.amber, C.orange, C.orangeDeep]);
const gOrangeH = LinearGradient(colors: [C.orangeDeep, C.orange, C.amber]);
const gWave = LinearGradient(colors: [C.orangeDeep, C.orange, C.amber, C.cyan, C.blue]);
const gBorder = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFFFFB86B), Color(0xFFB07CFF), Color(0xFF5CC8FF)]);

/// Library card tints: favourites, downloads, playlists, albums, artists, folders.
const cardTints = <Color>[
  Color(0xFFB0213F),
  Color(0xFF1D5FD6),
  Color(0xFF6D3FE0),
  Color(0xFFB7791F),
  Color(0xFF0E9F8E),
  Color(0xFF0891B2),
];

const artPalettes = <List<Color>>[
  [Color(0xFFFF7A1A), Color(0xFF8B2A9E)],
  [Color(0xFF2F8BFF), Color(0xFF22D3EE)],
  [Color(0xFFEC4899), Color(0xFF6D3FE0)],
  [Color(0xFFFFB13B), Color(0xFFFF3B5C)],
  [Color(0xFF14B8A6), Color(0xFF2F8BFF)],
  [Color(0xFF6D3FE0), Color(0xFF22D3EE)],
  [Color(0xFFFF4D00), Color(0xFF1D2A6B)],
];

const tsMuted = TextStyle(color: C.muted, fontSize: 13);
const tsTime = TextStyle(fontFamily: 'Poppins', color: C.text, fontSize: 13, fontFeatures: [FontFeature.tabularFigures()]);

TextStyle brand(double size, {FontWeight w = FontWeight.w700, Color color = C.text}) =>
    TextStyle(fontFamily: 'Poppins', fontWeight: w, fontSize: size, color: color, height: 1.15);

ThemeData buildTheme(bool arabic) {
  final family = arabic ? 'Tajawal' : 'Poppins';
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    fontFamily: family,
    fontFamilyFallback: const ['Tajawal', 'Poppins'],
    scaffoldBackgroundColor: C.bg,
    canvasColor: C.bg,
    colorScheme: const ColorScheme.dark(
      primary: C.orange,
      onPrimary: Colors.white,
      secondary: C.cyan,
      tertiary: C.purple,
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
    appBarTheme: const AppBarTheme(backgroundColor: Colors.transparent, elevation: 0, scrolledUnderElevation: 0, foregroundColor: C.text),
    iconTheme: const IconThemeData(color: C.text),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: C.surface,
      showDragHandle: true,
      dragHandleColor: C.muted,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28))),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: C.surface2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: TextStyle(fontFamily: family, color: C.text, fontSize: 15),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.orange : C.surface2),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: C.orange,
      inactiveTrackColor: Color(0x33FFFFFF),
      thumbColor: Colors.white,
      overlayColor: Color(0x33FF7A1A),
      trackHeight: 4,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.surface2,
      contentTextStyle: TextStyle(fontFamily: family, color: C.text, fontSize: 15),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    dividerTheme: const DividerThemeData(color: C.line, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: C.orange),
    textSelectionTheme: const TextSelectionThemeData(cursorColor: C.orange),
  );
}
