import 'package:flutter/material.dart';

import '../../config/app_brand.dart';

/// Colours sampled from the JIOP logo and from the 2027 artwork.
abstract final class JiopColors {
  static const ink = Color(0xFF14235A);
  static const inkSoft = Color(0xFF515E80);

  /// Letters of the logo; round tables.
  static const royal = Color(0xFF21409A);

  /// Eyelids of the logo; live surgery.
  static const lid = Color(0xFFBA1F25);

  /// Iris at the centre of the 2027 artwork; workshops.
  static const iris = Color(0xFF0B7A85);

  static const paper = Color(0xFFF2F5FB);
  static const sheet = Colors.white;
  static const rule = Color(0xFFD5DDEC);
}

/// Optician Sans, drawn from the letters of eye charts, sets titles and
/// figures. Atkinson Hyperlegible Next, drawn for low vision, sets the text.
abstract final class JiopType {
  static const display = 'OpticianSans';
  static const text = 'AtkinsonNext';

  static TextStyle chart(double size, {Color color = JiopColors.ink}) =>
      TextStyle(
        fontFamily: display,
        fontFamilyFallback: const [text],
        fontSize: size,
        letterSpacing: size * .03,
        color: color,
      );

  static const title = TextStyle(
    fontSize: 17,
    height: 1.3,
    fontWeight: FontWeight.w700,
    color: JiopColors.ink,
  );
  static const body = TextStyle(
    fontSize: 16,
    height: 1.45,
    color: JiopColors.ink,
  );
  static const detail = TextStyle(
    fontSize: 14.5,
    height: 1.35,
    color: JiopColors.inkSoft,
  );
}

ThemeData jiopTheme(AppBrand brand) {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: brand.primaryColor,
        primary: JiopColors.royal,
        error: JiopColors.lid,
      ).copyWith(
        surface: JiopColors.sheet,
        onSurface: JiopColors.ink,
        outlineVariant: JiopColors.rule,
      );
  const pill = StadiumBorder();
  const label = TextStyle(
    fontFamily: JiopType.text,
    fontSize: 16,
    fontWeight: FontWeight.w700,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    fontFamily: JiopType.text,
    scaffoldBackgroundColor: JiopColors.paper,
    splashFactory: InkSparkle.splashFactory,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        backgroundColor: JiopColors.royal,
        foregroundColor: Colors.white,
        shape: pill,
        textStyle: label,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        foregroundColor: JiopColors.royal,
        side: const BorderSide(color: JiopColors.royal, width: 1.4),
        shape: pill,
        textStyle: label,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: JiopColors.royal,
        textStyle: label,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: JiopColors.ink,
      contentTextStyle: TextStyle(
        fontFamily: JiopType.text,
        fontSize: 15,
        color: Colors.white,
      ),
    ),
    bottomSheetTheme: const BottomSheetThemeData(
      backgroundColor: JiopColors.sheet,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: JiopColors.rule,
      constraints: BoxConstraints(maxWidth: 520),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
    ),
  );
}
