import 'package:flutter/material.dart';
import 'package:graveyard/graveyard.dart';

/// Light emerald Bid Bounty palette mapped onto Graveyard's [GyThemeData],
/// matching the Stitch reference screens.
class BidBountyTheme {
  BidBountyTheme._();

  static const Color canvas = Color(0xFFF4FAF6);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color raised = Color(0xFFEAF3EE);
  static const Color hairline = Color(0xFFE1EBE5);
  static const Color hairlineStrong = Color(0xFFC9D8CF);

  static const Color ink = Color(0xFF10231B);
  static const Color inkSecondary = Color(0xFF4D665B);
  static const Color inkFaint = Color(0xFF7D9389);

  static const Color emerald = Color(0xFF0B6B4F);
  static const Color emeraldHover = Color(0xFF085740);
  static const Color emeraldTint = Color(0xFFE5F4ED);
  static const Color emeraldBorder = Color(0xFF9AC9B8);

  static const Color amber = Color(0xFFB7791F);
  static const Color amberTint = Color(0xFFFEF3DF);
  static const Color indigo = Color(0xFF4338CA);
  static const Color indigoTint = Color(0xFFEEF2FF);
  static const Color crimson = Color(0xFFD9383A);
  static const Color crimsonTint = Color(0xFFFDECEC);

  static const GyColors gyColors = GyColors(
    canvas: canvas,
    surface: surface,
    raised: raised,
    neutral: Color(0xFFE1EBE5),
    hairline: hairline,
    hairlineStrong: hairlineStrong,
    text: ink,
    textSecondary: inkSecondary,
    textFaint: inkFaint,
    accent: emerald,
    accentHover: emeraldHover,
    accentLight: emerald,
    accentTint: emeraldTint,
    accentBorder: emerald,
    accentSoft: Color(0x280B6B4F),
    success: Color(0xFF0E8A5B),
    warning: amber,
    error: crimson,
    onAccent: Colors.white,
    disabledFill: Color(0xFFE6EEE9),
    disabledText: Color(0xFF8AA096),
    disabledIcon: Color(0xFFA0B3AA),
    chipDisabledText: Color(0xFF8AA096),
    avatarRing: canvas,
    initialsStart: emerald,
    initialsEnd: Color(0xFF0F7F5E),
    initialsText: Colors.white,
    focusRing: Color(0x330B6B4F),
    errorRing: Color(0x28D9383A),
    loadingFill: Color(0xAA0B6B4F),
  );

  static GyThemeData gyTheme() {
    return GyThemeData(
      colors: gyColors,
      typography: GyTypography(colors: gyColors),
      brightness: Brightness.light,
    );
  }

  static ThemeData materialTheme() {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: canvas,
      canvasColor: canvas,
      cardColor: surface,
      dividerColor: hairlineStrong,
      colorScheme: const ColorScheme.light(
        primary: emerald,
        onPrimary: Colors.white,
        secondary: emeraldHover,
        onSecondary: Colors.white,
        error: crimson,
        onError: Colors.white,
        outline: hairlineStrong,
        surface: surface,
        onSurface: ink,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: canvas,
        foregroundColor: ink,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
      ),
      dividerTheme: const DividerThemeData(
        color: hairlineStrong,
        thickness: 1,
        space: 1,
      ),
    );
  }
}
