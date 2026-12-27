import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:graveyard/graveyard.dart';
import 'app_color_tokens.dart';

/// Central theme builder mapping [AppColorTokens] onto Graveyard's [GyThemeData]
/// and Flutter's [ThemeData].
class BidBountyTheme {
  BidBountyTheme._();

  /// Returns the active [AppColorTokens] based on the ambient brightness.
  static AppColorTokens of(BuildContext context) {
    final brightness = GyTheme.of(context).brightness;
    return brightness == Brightness.dark
        ? AppColorTokens.dark
        : AppColorTokens.light;
  }

  static GyColors gyColorsFor(AppColorTokens t) {
    return GyColors(
      canvas: t.background,
      surface: t.surface,
      raised: t.surfaceMuted,
      neutral: t.track,
      hairline: t.border,
      hairlineStrong: t.border,
      text: t.textPrimary,
      textSecondary: t.textSecondary,
      textFaint: t.textSecondary,
      accent: t.primary,
      accentHover: t.primaryPressed,
      accentLight: t.primaryPressed,
      accentTint: t.primarySoft,
      accentBorder: t.primary,
      accentSoft: t.primarySoft,
      success: t.primary,
      warning: t.catS.foreground,
      error: t.danger,
      onAccent: t.onPrimary,
      disabledFill: t.track,
      disabledText: t.textSecondary,
      disabledIcon: t.textSecondary,
      chipDisabledText: t.textSecondary,
      avatarRing: t.background,
      initialsStart: t.primary,
      initialsEnd: t.primaryPressed,
      initialsText: t.onPrimary,
      focusRing: t.primarySoft,
      errorRing: t.dangerSoft,
      loadingFill: t.primaryPressed,
    );
  }

  static GyThemeData gyThemeFor(AppColorTokens t) {
    final colors = gyColorsFor(t);
    return GyThemeData(
      colors: colors,
      typography: GyTypography(colors: colors),
      brightness: t.brightness,
    );
  }

  static SystemUiOverlayStyle overlayStyleFor(AppColorTokens t) {
    return SystemUiOverlayStyle(
      statusBarColor: t.background,
      statusBarIconBrightness:
          t.isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: t.brightness,
      systemNavigationBarColor: t.background,
      systemNavigationBarIconBrightness:
          t.isDark ? Brightness.light : Brightness.dark,
    );
  }

  static ThemeData materialThemeFor(AppColorTokens t) {
    final base = t.isDark
        ? ThemeData.dark(useMaterial3: true)
        : ThemeData.light(useMaterial3: true);

    return base.copyWith(
      brightness: t.brightness,
      scaffoldBackgroundColor: t.background,
      canvasColor: t.background,
      cardColor: t.surface,
      dividerColor: t.border,
      splashColor: t.primarySoft,
      highlightColor: t.primarySoft,
      colorScheme: ColorScheme(
        brightness: t.brightness,
        primary: t.primary,
        onPrimary: t.onPrimary,
        secondary: t.primarySoft,
        onSecondary: t.onPrimarySoft,
        error: t.danger,
        onError: t.onPrimary,
        surface: t.surface,
        onSurface: t.textPrimary,
        outline: t.border,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: t.background,
        foregroundColor: t.textPrimary,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        systemOverlayStyle: overlayStyleFor(t),
      ),
      dividerTheme: DividerThemeData(
        color: t.border,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
