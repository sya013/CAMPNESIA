import 'package:flutter/material.dart';
import 'constants.dart';

class AppTheme {
  static ThemeData commerceTheme(BuildContext context) => lightTheme(context);
  static ThemeData authTheme(BuildContext context) =>
      lightTheme(context).copyWith(
        textTheme: Theme.of(context).textTheme,
        primaryTextTheme: Theme.of(context).primaryTextTheme,
      );

  static ThemeData lightTheme(BuildContext context) {
    const layout = CampnesiaLayout();
    const scheme = ColorScheme.light(
      primary: CampnesiaColors.primary,
      onPrimary: CampnesiaColors.surface,
      secondary: CampnesiaColors.secondary,
      onSecondary: CampnesiaColors.text,
      surface: CampnesiaColors.surface,
      surfaceContainerLow: CampnesiaColors.panel,
      onSurface: CampnesiaColors.text,
      onSurfaceVariant: CampnesiaColors.muted,
      error: CampnesiaColors.error,
      onError: CampnesiaColors.surface,
      outline: CampnesiaColors.border,
    );
    const text = TextTheme(
      displaySmall: TextStyle(
          fontFamily: CampnesiaTypography.heading,
          fontSize: 48,
          height: 1.2,
          fontWeight: FontWeight.w700),
      headlineLarge: TextStyle(
          fontFamily: CampnesiaTypography.heading,
          fontSize: 32,
          height: 1.25,
          fontWeight: FontWeight.w600),
      headlineMedium: TextStyle(
          fontFamily: CampnesiaTypography.heading,
          fontSize: 28,
          height: 1.25,
          fontWeight: FontWeight.w600),
      headlineSmall: TextStyle(
          fontFamily: CampnesiaTypography.heading,
          fontSize: 24,
          height: 1.3,
          fontWeight: FontWeight.w600),
      titleLarge: TextStyle(
          fontFamily: CampnesiaTypography.heading,
          fontSize: 20,
          height: 1.35,
          fontWeight: FontWeight.w600),
      titleMedium: TextStyle(
          fontFamily: CampnesiaTypography.heading,
          fontSize: 16,
          height: 1.4,
          fontWeight: FontWeight.w600),
      titleSmall: TextStyle(
          fontFamily: CampnesiaTypography.heading,
          fontSize: 14,
          height: 1.4,
          fontWeight: FontWeight.w600),
      bodyLarge: TextStyle(fontSize: 16, height: 1.5),
      bodyMedium: TextStyle(fontSize: 14, height: 1.5),
      bodySmall:
          TextStyle(fontSize: 13, height: 1.45, color: CampnesiaColors.muted),
      labelLarge:
          TextStyle(fontSize: 15, height: 1.3, fontWeight: FontWeight.w600),
      labelMedium:
          TextStyle(fontSize: 12, height: 1.35, fontWeight: FontWeight.w600),
    );
    final primaryButton = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(
          horizontal: layout.space(5), vertical: layout.space(3))),
      shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: layout.controlRadius)),
      elevation: const WidgetStatePropertyAll(0),
      textStyle: const WidgetStatePropertyAll(TextStyle(
          fontFamily: CampnesiaTypography.family,
          fontSize: 15,
          fontWeight: FontWeight.w600)),
      backgroundColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.disabled)
              ? scheme.outline
              : scheme.primary),
      foregroundColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.disabled)
              ? scheme.onSurfaceVariant
              : scheme.onPrimary),
      overlayColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.pressed)
              ? scheme.onPrimary.withValues(alpha: .18)
              : scheme.onPrimary.withValues(alpha: .1)),
    );
    final secondaryButton = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
      padding: WidgetStatePropertyAll(EdgeInsets.symmetric(
          horizontal: layout.space(4), vertical: layout.space(3))),
      foregroundColor: WidgetStateProperty.resolveWith((states) =>
          states.contains(WidgetState.disabled)
              ? scheme.onSurfaceVariant
              : scheme.onSurface),
      shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: layout.controlRadius)),
      textStyle: const WidgetStatePropertyAll(TextStyle(
          fontFamily: CampnesiaTypography.family,
          fontSize: 15,
          fontWeight: FontWeight.w600)),
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      extensions: const [layout, OrderStatusColors(), CampnesiaBrand()],
      fontFamily: CampnesiaTypography.family,
      textTheme: text.apply(
          bodyColor: scheme.onSurface, displayColor: scheme.onSurface),
      scaffoldBackgroundColor: scheme.surface,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      visualDensity: VisualDensity.standard,
      elevatedButtonTheme: ElevatedButtonThemeData(style: primaryButton),
      filledButtonTheme: FilledButtonThemeData(style: primaryButton),
      outlinedButtonTheme: OutlinedButtonThemeData(style: secondaryButton),
      textButtonTheme: TextButtonThemeData(style: secondaryButton),
      iconButtonTheme: IconButtonThemeData(
          style: IconButton.styleFrom(
              minimumSize: const Size(48, 48),
              foregroundColor: scheme.onSurface,
              shape:
                  RoundedRectangleBorder(borderRadius: layout.controlRadius))),
      cardTheme: CardThemeData(
          shape: RoundedRectangleBorder(borderRadius: layout.cardRadius),
          color: CampnesiaColors.panel,
          elevation: 0),
      dialogTheme: DialogThemeData(
          backgroundColor: scheme.surface,
          shape: RoundedRectangleBorder(borderRadius: layout.cardRadius)),
      bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: scheme.surface,
          shape: RoundedRectangleBorder(borderRadius: layout.cardRadius)),
      appBarTheme: AppBarTheme(
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: true,
          titleTextStyle: text.titleMedium?.copyWith(color: scheme.onSurface)),
      navigationBarTheme: NavigationBarThemeData(
        indicatorShape:
            RoundedRectangleBorder(borderRadius: layout.controlRadius),
        backgroundColor: scheme.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: scheme.secondary,
        labelTextStyle: WidgetStateProperty.resolveWith((states) =>
            text.labelMedium!.copyWith(
                color: states.contains(WidgetState.selected)
                    ? scheme.primary
                    : scheme.onSurfaceVariant)),
        iconTheme: WidgetStateProperty.resolveWith((states) => IconThemeData(
            color: states.contains(WidgetState.selected)
                ? scheme.primary
                : scheme.onSurfaceVariant)),
      ),
      badgeTheme: BadgeThemeData(
          backgroundColor: scheme.primary, textColor: scheme.onPrimary),
      chipTheme: ChipThemeData(
          backgroundColor: CampnesiaColors.panel,
          selectedColor: scheme.primary,
          checkmarkColor: scheme.onPrimary,
          side: BorderSide.none,
          shape: const StadiumBorder(),
          labelStyle: TextStyle(
              fontFamily: CampnesiaTypography.family,
              fontSize: 13,
              color: scheme.onSurface),
          padding: EdgeInsets.all(layout.space(2))),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: CampnesiaColors.panel,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        contentPadding: EdgeInsets.symmetric(
            horizontal: layout.space(4), vertical: layout.space(4)),
        border: outlineInputBorder,
        enabledBorder: outlineInputBorder,
        focusedBorder: OutlineInputBorder(
            borderRadius: layout.controlRadius,
            borderSide: BorderSide(color: scheme.primary, width: 2)),
        hintStyle: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
      ),
      dividerColor: scheme.outline,
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
      textSelectionTheme: TextSelectionThemeData(
          cursorColor: scheme.primary,
          selectionColor: scheme.primary.withValues(alpha: .2),
          selectionHandleColor: scheme.primary),
    );
  }
}

const OutlineInputBorder outlineInputBorder = OutlineInputBorder(
  borderRadius: BorderRadius.all(Radius.circular(12)),
  borderSide: BorderSide.none,
);
