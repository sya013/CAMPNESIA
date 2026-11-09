import 'package:flutter/material.dart';
import 'constants.dart';

class AppTheme {
  static ThemeData commerceTheme(BuildContext context) {
    final base = authTheme(context);
    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: CampnesiaColors.background,
        foregroundColor: CampnesiaColors.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
            fontFamily: CampnesiaTypography.family,
            fontSize: 20,
            color: CampnesiaColors.text,
            fontWeight: FontWeight.w600),
      ),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
        backgroundColor: CampnesiaColors.primary,
        foregroundColor: CampnesiaColors.surface,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(
            fontFamily: CampnesiaTypography.family,
            fontSize: 15,
            fontWeight: FontWeight.w600),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      )),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
        foregroundColor: CampnesiaColors.primary,
        minimumSize: const Size(0, 46),
        side: const BorderSide(color: CampnesiaColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      )),
      textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(
        foregroundColor: CampnesiaColors.primary,
        textStyle: const TextStyle(
            fontFamily: CampnesiaTypography.family,
            fontSize: 15,
            fontWeight: FontWeight.w600),
      )),
      chipTheme: base.chipTheme.copyWith(
        backgroundColor: CampnesiaColors.surface,
        selectedColor: CampnesiaColors.softGreen,
        side: const BorderSide(color: CampnesiaColors.border),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        labelStyle: const TextStyle(
            fontFamily: CampnesiaTypography.family,
            fontSize: 13,
            color: CampnesiaColors.text),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      ),
      dividerColor: CampnesiaColors.border,
      dividerTheme: const DividerThemeData(
        color: CampnesiaColors.border,
        thickness: 1,
      ),
    );
  }

  /// Authentication inherits the same typography without changing form logic.
  static ThemeData authTheme(BuildContext context) {
    return Theme.of(context).copyWith(
      scaffoldBackgroundColor: CampnesiaColors.background,
      colorScheme: const ColorScheme.light(
        primary: CampnesiaColors.primary,
        onPrimary: CampnesiaColors.surface,
        secondary: CampnesiaColors.secondary,
        onSecondary: CampnesiaColors.surface,
        surface: CampnesiaColors.surface,
        onSurface: CampnesiaColors.text,
        error: CampnesiaColors.error,
        onError: CampnesiaColors.surface,
        outline: CampnesiaColors.border,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: CampnesiaColors.primary,
        selectionColor: CampnesiaColors.secondary.withValues(alpha: .2),
        selectionHandleColor: CampnesiaColors.primary,
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: CampnesiaColors.primary,
      ),
    );
  }

  static ThemeData lightTheme(BuildContext context) {
    return ThemeData(
      colorScheme: const ColorScheme.light(
        primary: CampnesiaColors.primary,
        onPrimary: CampnesiaColors.surface,
        secondary: CampnesiaColors.secondary,
        surface: CampnesiaColors.surface,
        onSurface: CampnesiaColors.text,
        error: CampnesiaColors.error,
        outline: CampnesiaColors.border,
      ),
      scaffoldBackgroundColor: kBackgroundColor,
      fontFamily: CampnesiaTypography.family,
      appBarTheme: const AppBarTheme(
          backgroundColor: kBackgroundColor, // Sesuaikan dengan background
          elevation: 0,
          iconTheme: IconThemeData(color: kTextColor),
          titleTextStyle: TextStyle(
              color: kTextColor,
              fontFamily: CampnesiaTypography.family,
              fontSize: 20,
              fontWeight: FontWeight.w600)),
      textTheme: const TextTheme(
        headlineLarge: TextStyle(
          fontSize: 28,
          height: 1.25,
          color: kTextColor,
          fontWeight: FontWeight.w700,
        ),
        headlineMedium: TextStyle(
          fontSize: 28,
          height: 1.25,
          color: kTextColor,
          fontWeight: FontWeight.w700,
        ),
        titleLarge: TextStyle(
          fontSize: 20,
          height: 1.35,
          color: kTextColor,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: TextStyle(
            fontSize: 16,
            height: 1.4,
            fontWeight: FontWeight.w600,
            color: kTextColor),
        bodyLarge: TextStyle(fontSize: 16, height: 1.5, color: kTextColor),
        bodyMedium: TextStyle(fontSize: 14, height: 1.5, color: kTextColor),
        bodySmall:
            TextStyle(fontSize: 13, height: 1.45, color: kSecondaryColor),
        labelLarge: TextStyle(
            fontSize: 15,
            height: 1.3,
            fontWeight: FontWeight.w600,
            color: kTextColor),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        floatingLabelBehavior: FloatingLabelBehavior.always,
        contentPadding: EdgeInsets.symmetric(
            horizontal: 20, vertical: 16), // Padding dirapikan
        enabledBorder: outlineInputBorder,
        focusedBorder: outlineInputBorder,
        border: outlineInputBorder,
        hintStyle: TextStyle(fontSize: 14, color: kSecondaryColor),
      ),
      visualDensity: VisualDensity.adaptivePlatformDensity,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          elevation: 0, // Hilangkan bayangan kasar
          backgroundColor: kPrimaryColor,
          foregroundColor: Colors.white,
          minimumSize: const Size(double.infinity, 48),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            fontFamily: CampnesiaTypography.family,
          ),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(12)),
          ),
        ),
      ),
    );
  }
}

const OutlineInputBorder outlineInputBorder = OutlineInputBorder(
  borderRadius: BorderRadius.all(Radius.circular(12)),
  borderSide: BorderSide(color: CampnesiaColors.border),
  gapPadding: 10,
);
