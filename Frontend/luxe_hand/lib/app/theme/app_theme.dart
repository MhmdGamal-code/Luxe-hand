import 'package:flutter/material.dart';

class LuxColors {
  LuxColors._();

  static const ink = Color(0xFF171713);
  static const charcoal = Color(0xFF24231D);
  static const cream = Color(0xFFF1EADF);
  static const gold = Color(0xFFC5A46D);
  static const stone = Color(0xFFAAA295);
}

class LuxTheme {
  LuxTheme._();

  static ThemeData get dark => _build(brightness: Brightness.dark);
  static ThemeData get light => _build(brightness: Brightness.light);

  static ThemeData _build({required Brightness brightness}) {
    final isDark = brightness == Brightness.dark;
    final background = isDark ? LuxColors.ink : LuxColors.cream;
    final surface = isDark ? LuxColors.charcoal : LuxColors.cream;
    final foreground = isDark ? LuxColors.cream : LuxColors.ink;
    final scheme = ColorScheme(
      brightness: brightness,
      primary: LuxColors.gold,
      onPrimary: LuxColors.ink,
      secondary: LuxColors.stone,
      onSecondary: LuxColors.ink,
      error: LuxColors.gold,
      onError: LuxColors.ink,
      surface: surface,
      onSurface: foreground,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: background,
      canvasColor: background,
      dividerColor: isDark ? LuxColors.stone.withValues(alpha: .22) : LuxColors.stone.withValues(alpha: .4),
      textTheme: ThemeData(brightness: brightness).textTheme.apply(
            bodyColor: foreground,
            displayColor: foreground,
          ),
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        foregroundColor: foreground,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: foreground,
          fontSize: 19,
          fontWeight: FontWeight.w700,
        ),
      ),
      cardTheme: CardThemeData(
        color: surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: surface,
        hintStyle: TextStyle(color: LuxColors.stone.withValues(alpha: .8)),
        labelStyle: TextStyle(color: LuxColors.stone),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: BorderSide(color: LuxColors.stone.withValues(alpha: .2)),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(15),
          borderSide: const BorderSide(color: LuxColors.gold, width: 1.4),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          foregroundColor: LuxColors.ink,
          backgroundColor: LuxColors.gold,
          minimumSize: const Size.fromHeight(54),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
          textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: foreground,
          side: BorderSide(color: LuxColors.gold.withValues(alpha: .75)),
          minimumSize: const Size.fromHeight(52),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        ),
      ),
      bottomNavigationBarTheme: BottomNavigationBarThemeData(
        backgroundColor: surface,
        selectedItemColor: LuxColors.gold,
        unselectedItemColor: LuxColors.stone,
        type: BottomNavigationBarType.fixed,
        elevation: 0,
      ),
    );
  }
}
