import 'package:flutter/material.dart';

class EsharaColors {
  static const Color deepNavy = Color(0xFF060E1F);
  static const Color surfaceNavy = Color(0xFF0D1830);
  static const Color cardNavy = Color(0xFF132242);
  static const Color skyBlue = Color(0xFF38BDF8);
  static const Color cyanGlow = Color(0xFF22D3EE);
  static const Color coolWhite = Color(0xFFF0F7FF);
  static const Color mutedSlate = Color(0xFF94A3B8);
  static const Color borderGlow = Color(0x3338BDF8);
  static const Color successGreen = Color(0xFF34D399);
  static const Color warningAmber = Color(0xFFFBBF24);
  static const Color dangerRed = Color(0xFFF87171);
}

class EsharaTheme {
  static ThemeData buildTheme({required double textScale}) {
    final base = ThemeData.dark(useMaterial3: true);
    return base.copyWith(
      scaffoldBackgroundColor: EsharaColors.deepNavy,
      colorScheme: const ColorScheme.dark(
        primary: EsharaColors.skyBlue,
        secondary: EsharaColors.cyanGlow,
        surface: EsharaColors.surfaceNavy,
        onPrimary: EsharaColors.deepNavy,
        onSecondary: EsharaColors.deepNavy,
        onSurface: EsharaColors.coolWhite,
        error: EsharaColors.dangerRed,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        foregroundColor: EsharaColors.coolWhite,
      ),
      cardTheme: CardThemeData(
        color: EsharaColors.cardNavy.withValues(alpha: 0.78),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: EsharaColors.borderGlow, width: 1),
        ),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: EsharaColors.skyBlue,
          foregroundColor: EsharaColors.deepNavy,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: EsharaColors.coolWhite,
          side: const BorderSide(color: EsharaColors.borderGlow, width: 1.2),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: EsharaColors.surfaceNavy.withValues(alpha: 0.95),
        indicatorColor: EsharaColors.skyBlue.withValues(alpha: 0.18),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return TextStyle(
            fontSize: 12 * textScale,
            fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
            color: selected ? EsharaColors.skyBlue : EsharaColors.mutedSlate,
          );
        }),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? EsharaColors.skyBlue : EsharaColors.mutedSlate,
          );
        }),
      ),
      textTheme: base.textTheme.apply(
        bodyColor: EsharaColors.coolWhite,
        displayColor: EsharaColors.coolWhite,
      ),
    );
  }
}
