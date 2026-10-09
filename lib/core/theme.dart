import 'package:flutter/material.dart';

/// Palette from the "Hamstash expense tracker design" Claude Design project.
abstract final class Hs {
  // Text and outlines
  static const ink = Color(0xFF4A3022);
  static const inkDark = Color(0xFF2B1A11);
  static const brown = Color(0xFF6E4C3A);
  static const muted = Color(0xFF8A6A58);
  static const faint = Color(0xFFC9B49E);
  static const placeholder = Color(0xFFB39A84);
  static const link = Color(0xFFA0612F);

  // Surfaces
  static const cream = Color(0xFFFFF8EC);
  static const yellow = Color(0xFFFFE08A);
  static const yellowLight = Color(0xFFFFEDB5);
  static const peach = Color(0xFFFFF3E0);
  static const line = Color(0xFFF0E1CB);
  static const divider = Color(0xFFF5EBDD);
  static const fieldBorder = Color(0xFFEADBC6);
  static const handle = Color(0xFFE3D2BC);
  static const errorBg = Color(0xFFFFF1F3);

  // Money and status
  static const green = Color(0xFF2F7D5B);
  static const red = Color(0xFFC2465A);
  static const mint = Color(0xFF82C7A8);
  static const mintLight = Color(0xFFA3DCC3);
  static const pink = Color(0xFFF4A3B3);
  static const pinkLight = Color(0xFFFAD0D7);
  static const warnBar = Color(0xFFF2B33D);
  static const warnText = Color(0xFF9A6A12);
  static const overBar = Color(0xFFE0576B);
}

// The bundled fonts are variable fonts. FontWeight alone doesn't reliably
// move the weight axis, so these helpers set the variation too.

TextStyle nunito(double size, {FontWeight weight = FontWeight.w700, Color? color, double? height}) => TextStyle(
      fontFamily: 'Nunito',
      fontSize: size,
      fontWeight: weight,
      fontVariations: [FontVariation.weight(weight.value.toDouble())],
      color: color,
      height: height,
    );

/// Headings and amounts. The design always uses Fredoka at weight 600.
TextStyle fredoka(double size, {Color? color, double? height}) => TextStyle(
      fontFamily: 'Fredoka',
      fontSize: size,
      fontWeight: FontWeight.w600,
      fontVariations: const [FontVariation.weight(600)],
      color: color,
      height: height,
    );

ThemeData buildTheme() {
  final scheme = ColorScheme.fromSeed(
    seedColor: Hs.yellow,
    primary: Hs.ink,
    onPrimary: Hs.yellow,
    secondary: Hs.yellow,
    onSecondary: Hs.ink,
    surface: Hs.cream,
    onSurface: Hs.ink,
    error: Hs.red,
  );
  final body = nunito(15, weight: FontWeight.w600, color: Hs.ink);

  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: Hs.cream,
    fontFamily: 'Nunito',
    textTheme: TextTheme(
      bodyLarge: body.copyWith(fontSize: 16),
      bodyMedium: body,
      bodySmall: body.copyWith(fontSize: 13),
      labelLarge: nunito(15, weight: FontWeight.w800, color: Hs.ink),
    ),
    iconTheme: const IconThemeData(color: Hs.ink, weight: 500),
    textSelectionTheme: const TextSelectionThemeData(
      cursorColor: Hs.ink,
      selectionColor: Hs.yellowLight,
      selectionHandleColor: Hs.ink,
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: Hs.cream,
      dragHandleColor: Hs.handle,
      dragHandleSize: Size(40, 5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
    ),
    datePickerTheme: DatePickerThemeData(
      backgroundColor: Hs.cream,
      headerBackgroundColor: Hs.yellow,
      headerForegroundColor: Hs.ink,
      todayBorder: const BorderSide(color: Hs.ink),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
    ),
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: Hs.ink, borderRadius: BorderRadius.circular(10)),
      textStyle: nunito(12, color: Hs.cream),
    ),
  );
}
