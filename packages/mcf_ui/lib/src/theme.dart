import 'package:flutter/material.dart';

import 'tokens.dart';

/// Building light/dark [ThemeData] from semantic tokens + Poppins.
/// if the font is absent, Flutter falls back gracefully.
ThemeData buildMcfTheme(Brightness brightness) {
  // Picking the semantic colour set for this brightness.
  // Everything below reads from `colors` — never from raw hex values.
  final colors = brightness == Brightness.dark ? AppColors.dark : AppColors.light;

  // Mapping our semantic tokens onto Material 3's ColorScheme.
  // Widgets that use Theme.of(context).colorScheme will land on these.
  final scheme = ColorScheme(
    brightness: brightness,
    primary: colors.primary,
    onPrimary: colors.onPrimary,
    primaryContainer: colors.primaryContainer,
    onPrimaryContainer: colors.onPrimaryContainer,
    secondary: colors.info,
    onSecondary: colors.onInfo,
    secondaryContainer: colors.infoContainer,
    onSecondaryContainer: colors.onInfoContainer,
    surface: colors.surface,
    onSurface: colors.onSurface,
    surfaceContainerHighest: colors.surfaceAlt,
    onSurfaceVariant: colors.muted,
    error: colors.error,
    onError: colors.onError,
    errorContainer: colors.errorContainer,
    onErrorContainer: colors.onErrorContainer,
    outline: colors.outline,
    outlineVariant: colors.outline,
    scrim: colors.scrim,
  );

  // Helper: every text style in the app is Poppins with an explicit
  // size/height/weight/colour, so components never invent their own.
  TextStyle text(double size, double height, FontWeight w, Color color,
          {double? letterSpacing}) =>
      TextStyle(
        fontFamily: 'Poppins',
        fontSize: size,
        height: height,
        fontWeight: w,
        color: color,
        letterSpacing: letterSpacing,
      );

  // The type scale. Heights are line-height ratios (e.g. 34/28 ≈ 1.21)
  // so text stays readable when the user scales text to 200%.
  final textTheme = TextTheme(
    displaySmall: text(28, 34 / 28, FontWeight.w700, colors.onBackground),
    headlineSmall: text(22, 28 / 22, FontWeight.w600, colors.onBackground),
    titleMedium: text(16, 24 / 16, FontWeight.w600, colors.onBackground),
    titleSmall: text(14, 20 / 14, FontWeight.w600, colors.onBackground),
    bodyLarge: text(16, 24 / 16, FontWeight.w400, colors.onBackground),
    bodyMedium: text(15, 22 / 15, FontWeight.w400, colors.onBackground),
    bodySmall: text(13, 19 / 13, FontWeight.w400, colors.muted),
    labelLarge: text(15, 20 / 15, FontWeight.w600, colors.onBackground),
    labelMedium: text(13, 18 / 13, FontWeight.w600, colors.onBackground),
    labelSmall: text(11, 16 / 11, FontWeight.w600, colors.muted),
  );

  // Assembling the final ThemeData.
  // `extensions: [colors]` is what makes AppColors.of(context) work.
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: scheme,
    scaffoldBackgroundColor: colors.background,
    canvasColor: colors.background,
    fontFamily: 'Poppins',
    textTheme: textTheme,
    extensions: [colors],

    // App bars: flat (elevation 0), left-aligned title, token colours.
    appBarTheme: AppBarTheme(
      backgroundColor: colors.background,
      foregroundColor: colors.onBackground,
      elevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleMedium,
    ),

    // Dividers: subtle token outline at 35% opacity (decorative only,
    // so it does not need to pass text-contrast rules).
    dividerTheme: DividerThemeData(color: colors.outline.withValues(alpha: 0.35), thickness: 1),

    // Default icon size/colour. Components override size where needed.
    iconTheme: IconThemeData(color: colors.onSurface, size: 22),

    // Buttons: minimum 48dp touch targets everywhere (a11y requirement),
    // consistent corner radius + label style from the type scale.
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: AppRadii.medium),
        textStyle: textTheme.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 52),
        shape: RoundedRectangleBorder(borderRadius: AppRadii.medium),
        side: BorderSide(color: colors.outlineStrong),
        textStyle: textTheme.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(48, 48),
        textStyle: textTheme.labelLarge,
      ),
    ),

    // Text fields: filled surface, strong outline, 2px primary focus ring,
    // 2px error ring — focus/error is never communicated by colour alone
    // in our own widgets (icons + messages accompany it).
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: colors.surface,
      border: OutlineInputBorder(
        borderRadius: AppRadii.medium,
        borderSide: BorderSide(color: colors.outlineStrong),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: AppRadii.medium,
        borderSide: BorderSide(color: colors.outlineStrong),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: AppRadii.medium,
        borderSide: BorderSide(color: colors.primary, width: 2),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: AppRadii.medium,
        borderSide: BorderSide(color: colors.error, width: 2),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),

    // Snackbars: floating, inverted (scrim background, background-coloured
    // text) so they stay readable on both themes.
    snackBarTheme: SnackBarThemeData(
      backgroundColor: colors.scrim,
      contentTextStyle: text(14, 20 / 14, FontWeight.w400, colors.background),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: AppRadii.medium),
    ),

    // Bottom sheets + dialogs: token background, rounded corners from
    // the radii scale (xl for sheets, lg for dialogs).
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: colors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadii.xl)),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: colors.background,
      shape: RoundedRectangleBorder(borderRadius: AppRadii.large),
    ),
  );
}

/// Convenience getters used by MaterialApp in lib/app.dart
ThemeData get mcfLightTheme => buildMcfTheme(Brightness.light);
ThemeData get mcfDarkTheme => buildMcfTheme(Brightness.dark);