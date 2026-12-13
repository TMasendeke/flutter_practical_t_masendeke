import 'package:flutter/material.dart';

/// Semantic colour tokens. This is the ONLY place light/dark colours are
/// defined; components never hard-code raw colours.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.surface,
    required this.surfaceAlt,
    required this.onBackground,
    required this.onSurface,
    required this.muted,
    required this.primary,
    required this.onPrimary,
    required this.primaryContainer,
    required this.onPrimaryContainer,
    required this.success,
    required this.onSuccess,
    required this.successContainer,
    required this.onSuccessContainer,
    required this.warning,
    required this.onWarning,
    required this.warningContainer,
    required this.onWarningContainer,
    required this.error,
    required this.onError,
    required this.errorContainer,
    required this.onErrorContainer,
    required this.info,
    required this.onInfo,
    required this.infoContainer,
    required this.onInfoContainer,
    required this.outline,
    required this.outlineStrong,
    required this.scrim,
    required this.walletButtonBackground,
    required this.walletButtonForeground,
  });

  final Color background;
  final Color surface;
  final Color surfaceAlt;
  final Color onBackground;
  final Color onSurface;
  final Color muted;
  final Color primary;
  final Color onPrimary;
  final Color primaryContainer;
  final Color onPrimaryContainer;
  final Color success;
  final Color onSuccess;
  final Color successContainer;
  final Color onSuccessContainer;
  final Color warning;
  final Color onWarning;
  final Color warningContainer;
  final Color onWarningContainer;
  final Color error;
  final Color onError;
  final Color errorContainer;
  final Color onErrorContainer;
  final Color info;
  final Color onInfo;
  final Color infoContainer;
  final Color onInfoContainer;
  final Color outline;
  final Color outlineStrong;
  final Color scrim;
  final Color walletButtonBackground;
  final Color walletButtonForeground;

  static const AppColors light = AppColors(
    background: Color(0xFFFFFFFF),
    surface: Color(0xFFF4F6F8),
    surfaceAlt: Color(0xFFE8EDF1),
    onBackground: Color(0xFF101828),
    onSurface: Color(0xFF101828),
    muted: Color(0xFF475467),
    primary: Color(0xFF0B5CAD),
    onPrimary: Color(0xFFFFFFFF),
    primaryContainer: Color(0xFFDCEBF8),
    onPrimaryContainer: Color(0xFF073763),
    success: Color(0xFF137333),
    onSuccess: Color(0xFFFFFFFF),
    successContainer: Color(0xFFDFF2E3),
    onSuccessContainer: Color(0xFF0B4D24),
    warning: Color(0xFF93370D),
    onWarning: Color(0xFFFFFFFF),
    warningContainer: Color(0xFFFEF0C7),
    onWarningContainer: Color(0xFF7A2E0E),
    error: Color(0xFFB42318),
    onError: Color(0xFFFFFFFF),
    errorContainer: Color(0xFFFDECEA),
    onErrorContainer: Color(0xFF7A1F16),
    info: Color(0xFF175CD3),
    onInfo: Color(0xFFFFFFFF),
    infoContainer: Color(0xFFE0EAFF),
    onInfoContainer: Color(0xFF0B3A8A),
    outline: Color(0xFF98A2B3),
    outlineStrong: Color(0xFF667085),
    scrim: Color(0xFF101828),
    walletButtonBackground: Color(0xFF000000),
    walletButtonForeground: Color(0xFFFFFFFF),
  );

  static const AppColors dark = AppColors(
    background: Color(0xFF0B111E),
    surface: Color(0xFF131C2E),
    surfaceAlt: Color(0xFF1C2940),
    onBackground: Color(0xFFF2F4F7),
    onSurface: Color(0xFFF2F4F7),
    muted: Color(0xFFC3CEDD),
    primary: Color(0xFF84CAFF),
    onPrimary: Color(0xFF06233F),
    primaryContainer: Color(0xFF123B66),
    onPrimaryContainer: Color(0xFFD6E9FF),
    success: Color(0xFF32D583),
    onSuccess: Color(0xFF052E16),
    successContainer: Color(0xFF0C3B2E),
    onSuccessContainer: Color(0xFFA6F4C5),
    warning: Color(0xFFFDB022),
    onWarning: Color(0xFF3A2200),
    warningContainer: Color(0xFF4A2E06),
    onWarningContainer: Color(0xFFFEE4A8),
    error: Color(0xFFF97066),
    onError: Color(0xFF3A0E0A),
    errorContainer: Color(0xFF4A1813),
    onErrorContainer: Color(0xFFFECDCA),
    info: Color(0xFF84CAFF),
    onInfo: Color(0xFF06233F),
    infoContainer: Color(0xFF123B66),
    onInfoContainer: Color(0xFFD1E9FF),
    outline: Color(0xFF8494AB),
    outlineStrong: Color(0xFFB8C2D1),
    scrim: Color(0xFF000000),
    walletButtonBackground: Color(0xFFFFFFFF),
    walletButtonForeground: Color(0xFF000000),
  );

// Retrieves the current [AppColors] from the [BuildContext].
  static AppColors of(BuildContext context) {
    final ext = Theme.of(context).extension<AppColors>();
    if (ext != null) return ext;
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }

/// Creates a copy of this [AppColors] with the given fields replaced by new values.
  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceAlt,
    Color? onBackground,
    Color? onSurface,
    Color? muted,
    Color? primary,
    Color? onPrimary,
    Color? primaryContainer,
    Color? onPrimaryContainer,
    Color? success,
    Color? onSuccess,
    Color? successContainer,
    Color? onSuccessContainer,
    Color? warning,
    Color? onWarning,
    Color? warningContainer,
    Color? onWarningContainer,
    Color? error,
    Color? onError,
    Color? errorContainer,
    Color? onErrorContainer,
    Color? info,
    Color? onInfo,
    Color? infoContainer,
    Color? onInfoContainer,
    Color? outline,
    Color? outlineStrong,
    Color? scrim,
    Color? walletButtonBackground,
    Color? walletButtonForeground,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceAlt: surfaceAlt ?? this.surfaceAlt,
      onBackground: onBackground ?? this.onBackground,
      onSurface: onSurface ?? this.onSurface,
      muted: muted ?? this.muted,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryContainer: primaryContainer ?? this.primaryContainer,
      onPrimaryContainer: onPrimaryContainer ?? this.onPrimaryContainer,
      success: success ?? this.success,
      onSuccess: onSuccess ?? this.onSuccess,
      successContainer: successContainer ?? this.successContainer,
      onSuccessContainer: onSuccessContainer ?? this.onSuccessContainer,
      warning: warning ?? this.warning,
      onWarning: onWarning ?? this.onWarning,
      warningContainer: warningContainer ?? this.warningContainer,
      onWarningContainer: onWarningContainer ?? this.onWarningContainer,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      errorContainer: errorContainer ?? this.errorContainer,
      onErrorContainer: onErrorContainer ?? this.onErrorContainer,
      info: info ?? this.info,
      onInfo: onInfo ?? this.onInfo,
      infoContainer: infoContainer ?? this.infoContainer,
      onInfoContainer: onInfoContainer ?? this.onInfoContainer,
      outline: outline ?? this.outline,
      outlineStrong: outlineStrong ?? this.outlineStrong,
      scrim: scrim ?? this.scrim,
      walletButtonBackground: walletButtonBackground ?? this.walletButtonBackground,
      walletButtonForeground: walletButtonForeground ?? this.walletButtonForeground,
    );
  }

/// Linearly interpolate between two [AppColors] objects.
  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    Color c(Color a, Color b) => Color.lerp(a, b, t)!;
    return AppColors(
      background: c(background, other.background),
      surface: c(surface, other.surface),
      surfaceAlt: c(surfaceAlt, other.surfaceAlt),
      onBackground: c(onBackground, other.onBackground),
      onSurface: c(onSurface, other.onSurface),
      muted: c(muted, other.muted),
      primary: c(primary, other.primary),
      onPrimary: c(onPrimary, other.onPrimary),
      primaryContainer: c(primaryContainer, other.primaryContainer),
      onPrimaryContainer: c(onPrimaryContainer, other.onPrimaryContainer),
      success: c(success, other.success),
      onSuccess: c(onSuccess, other.onSuccess),
      successContainer: c(successContainer, other.successContainer),
      onSuccessContainer: c(onSuccessContainer, other.onSuccessContainer),
      warning: c(warning, other.warning),
      onWarning: c(onWarning, other.onWarning),
      warningContainer: c(warningContainer, other.warningContainer),
      onWarningContainer: c(onWarningContainer, other.onWarningContainer),
      error: c(error, other.error),
      onError: c(onError, other.onError),
      errorContainer: c(errorContainer, other.errorContainer),
      onErrorContainer: c(onErrorContainer, other.onErrorContainer),
      info: c(info, other.info),
      onInfo: c(onInfo, other.onInfo),
      infoContainer: c(infoContainer, other.infoContainer),
      onInfoContainer: c(onInfoContainer, other.onInfoContainer),
      outline: c(outline, other.outline),
      outlineStrong: c(outlineStrong, other.outlineStrong),
      scrim: c(scrim, other.scrim),
      walletButtonBackground: c(walletButtonBackground, other.walletButtonBackground),
      walletButtonForeground: c(walletButtonForeground, other.walletButtonForeground),
    );
  }
}

/// Spacing scale (4-pt grid).
abstract final class AppSpacing {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
  static const double screenPadding = 20;
  static const double minTouchTarget = 48;
}

/// Corner radii.
abstract final class AppRadii {
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double pill = 999;
  static BorderRadius get small => BorderRadius.circular(sm);
  static BorderRadius get medium => BorderRadius.circular(md);
  static BorderRadius get large => BorderRadius.circular(lg);
  static BorderRadius get extraLarge => BorderRadius.circular(xl);
  static BorderRadius get pillShape => BorderRadius.circular(pill);
}

/// Motion tokens. Honour [MediaQuery.disableAnimations] at call sites.
abstract final class AppMotion {
  static const Duration fast = Duration(milliseconds: 150);
  static const Duration normal = Duration(milliseconds: 250);
  static const Duration slow = Duration(milliseconds: 400);
  static const Curve standard = Curves.easeInOut;
  static const Curve emphasized = Curves.easeOutCubic;
}