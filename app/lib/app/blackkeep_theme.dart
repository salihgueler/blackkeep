import 'package:flutter/material.dart';

abstract final class BlackkeepColors {
  static const deepStone = Color(0xFF14171A);
  static const slate = Color(0xFF20272C);
  static const iron = Color(0xFF30383C);
  static const ash = Color(0xFF9AA0A0);
  static const bone = Color(0xFFDED3B5);
  static const parchment = Color(0xFFC9B98E);
  static const candle = Color(0xFFF1B84B);
  static const oxblood = Color(0xFF7C2931);
  static const brass = Color(0xFFA37A32);
  static const ward = Color(0xFF4BB6A5);
  static const corruption = Color(0xFF67506F);
  static const fire = Color(0xFFE76032);
}

abstract final class BlackkeepTheme {
  static ThemeData get data {
    final scheme = ColorScheme.fromSeed(
      seedColor: BlackkeepColors.brass,
      brightness: Brightness.dark,
      surface: BlackkeepColors.slate,
      error: BlackkeepColors.fire,
    );

    return ThemeData(
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: BlackkeepColors.deepStone,
      splashFactory: InkSparkle.splashFactory,
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: BlackkeepColors.candle,
        selectionColor: Color(0x667C2931),
        selectionHandleColor: BlackkeepColors.candle,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: BlackkeepColors.deepStone.withValues(alpha: 0.72),
        labelStyle: const TextStyle(color: BlackkeepColors.parchment),
        hintStyle: const TextStyle(color: BlackkeepColors.ash),
        counterStyle: const TextStyle(color: BlackkeepColors.ash),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 15,
        ),
        enabledBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: BlackkeepColors.iron),
          borderRadius: BorderRadius.all(Radius.circular(3)),
        ),
        focusedBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: BlackkeepColors.candle, width: 1.5),
          borderRadius: BorderRadius.all(Radius.circular(3)),
        ),
        errorBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: BlackkeepColors.fire),
          borderRadius: BorderRadius.all(Radius.circular(3)),
        ),
        focusedErrorBorder: const OutlineInputBorder(
          borderSide: BorderSide(color: BlackkeepColors.fire, width: 1.5),
          borderRadius: BorderRadius.all(Radius.circular(3)),
        ),
      ),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          color: BlackkeepColors.bone,
          fontSize: 38,
          height: 1.04,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.4,
        ),
        headlineMedium: TextStyle(
          color: BlackkeepColors.bone,
          fontSize: 25,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
        titleLarge: TextStyle(
          color: BlackkeepColors.bone,
          fontSize: 18,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.8,
        ),
        bodyLarge: TextStyle(
          color: BlackkeepColors.bone,
          fontSize: 16,
          height: 1.45,
        ),
        bodyMedium: TextStyle(
          color: BlackkeepColors.parchment,
          fontSize: 14,
          height: 1.45,
        ),
        labelLarge: TextStyle(
          color: BlackkeepColors.deepStone,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.1,
        ),
      ),
      focusColor: BlackkeepColors.candle.withValues(alpha: 0.16),
    );
  }
}
