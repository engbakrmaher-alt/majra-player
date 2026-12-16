import 'package:flutter/material.dart';

/// Majra palette — clean white surfaces, fresh green accent, soft mint waves.
class C {
  static const bg = Color(0xFFF5FAF7);
  static const bg2 = Color(0xFFEAF5EE);
  static const surface = Colors.white;
  static const surface2 = Color(0xFFF1F6F3);
  static const line = Color(0xFFE2EBE5);
  static const green = Color(0xFF22B455);
  static const greenDeep = Color(0xFF0E8A3B);
  static const greenLight = Color(0xFF5CD98A);
  static const mint = Color(0xFFDDF5E6);
  static const amber = Color(0xFFFFB13B);
  static const cyan = Color(0xFF22D3EE);
  static const blue = Color(0xFF2F8BFF);
  static const purple = Color(0xFF8B5CF6);
  static const pink = Color(0xFFEC4899);
  static const red = Color(0xFFFF4D5E);
  static const teal = Color(0xFF14B8A6);
  static const text = Color(0xFF14211A);
  static const muted = Color(0xFF7B8881);
  static const icon = Color(0xFF55625B);
  static const dark = Color(0xFF0B1410);
}

const gGreen = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [C.greenLight, C.green, C.greenDeep]);
const gGreenH = LinearGradient(colors: [C.greenDeep, C.green, C.greenLight]);

/// One soft, cheap shadow used by the white cards.
const softShadow = [BoxShadow(color: Color(0x1A0E3B22), blurRadius: 14, offset: Offset(0, 5))];
const greenShadow = [BoxShadow(color: Color(0x5522B455), blurRadius: 14, offset: Offset(0, 5))];

const artPalettes = <List<Color>>[
  [Color(0xFF34C46A), Color(0xFF0E7A55)],
  [Color(0xFF2F8BFF), Color(0xFF22D3EE)],
  [Color(0xFFEC4899), Color(0xFF6D3FE0)],
  [Color(0xFFFFB13B), Color(0xFFFF4D5E)],
  [Color(0xFF14B8A6), Color(0xFF2F8BFF)],
  [Color(0xFF6D3FE0), Color(0xFF22D3EE)],
  [Color(0xFF0E8A3B), Color(0xFF1D2A6B)],
];

const tsMuted = TextStyle(color: C.muted, fontSize: 13);
const tsTime = TextStyle(fontFamily: 'Poppins', color: C.muted, fontSize: 13, fontFeatures: [FontFeature.tabularFigures()]);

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
      surfaceContainerLowest: C.bg,
      surfaceContainerLow: C.surface,
      surfaceContainer: C.surface,
      surfaceContainerHigh: C.surface2,
      surfaceContainerHighest: C.surface2,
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
    switchTheme: SwitchThemeData(
      thumbColor: const WidgetStatePropertyAll(Colors.white),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? C.green : const Color(0xFFD5DED8)),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    ),
    sliderTheme: const SliderThemeData(
      activeTrackColor: C.green,
      inactiveTrackColor: Color(0xFFDCE4DF),
      thumbColor: Colors.white,
      overlayColor: Color(0x3322B455),
      trackHeight: 4,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: C.dark,
      contentTextStyle: TextStyle(fontFamily: family, color: Colors.white, fontSize: 15),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    ),
    listTileTheme: const ListTileThemeData(iconColor: C.icon, textColor: C.text),
    dividerTheme: const DividerThemeData(color: C.line, space: 1),
    progressIndicatorTheme: const ProgressIndicatorThemeData(color: C.green),
    textSelectionTheme: const TextSelectionThemeData(cursorColor: C.green),
  );
}
