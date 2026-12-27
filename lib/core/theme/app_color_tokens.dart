import 'package:flutter/material.dart';

/// Semantic fill + foreground pair used by badges, chips, and podium cards.
@immutable
class ChipColorPair {
  const ChipColorPair({required this.background, required this.foreground});

  final Color background;
  final Color foreground;
}

/// Centralized color tokens for the Soft Indigo theme system.
///
/// No widget outside `lib/core/theme/` should contain raw hex color values.
@immutable
class AppColorTokens {
  const AppColorTokens({
    required this.brightness,
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.border,
    required this.textPrimary,
    required this.textSecondary,
    required this.primary,
    required this.primaryPressed,
    required this.onPrimary,
    required this.primarySoft,
    required this.onPrimarySoft,
    required this.track,
    required this.danger,
    required this.dangerSoft,
    required this.catS,
    required this.catA,
    required this.catB,
    required this.catC,
    required this.catOther,
    required this.podiumWinner,
  });

  final Brightness brightness;
  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color border;
  final Color textPrimary;
  final Color textSecondary;
  final Color primary;
  final Color primaryPressed;
  final Color onPrimary;
  final Color primarySoft;
  final Color onPrimarySoft;
  final Color track;
  final Color danger;
  final Color dangerSoft;

  final ChipColorPair catS;
  final ChipColorPair catA;
  final ChipColorPair catB;
  final ChipColorPair catC;
  final ChipColorPair catOther;
  final ChipColorPair podiumWinner;

  bool get isDark => brightness == Brightness.dark;

  /// Role chips (BAT, BOWL, AR, WK) all share `primarySoft` / `onPrimarySoft`.
  ChipColorPair get roleChip => ChipColorPair(
        background: primarySoft,
        foreground: onPrimarySoft,
      );

  /// Env badge uses `surfaceMuted` / `textSecondary`.
  ChipColorPair get envBadge => ChipColorPair(
        background: surfaceMuted,
        foreground: textSecondary,
      );

  ChipColorPair categoryColors(String code) {
    switch (code.trim().toUpperCase()) {
      case 'S':
        return catS;
      case 'A':
        return catA;
      case 'B':
        return catB;
      case 'C':
        return catC;
      default:
        return catOther;
    }
  }

  /// Exact Soft Indigo **light** palette from the design specification.
  static const AppColorTokens light = AppColorTokens(
    brightness: Brightness.light,
    background: Color(0xFFF7F6F3),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFF1EFEA),
    border: Color(0xFFE4E2DC),
    textPrimary: Color(0xFF2B2D3A),
    textSecondary: Color(0xFF686A78),
    primary: Color(0xFF5A64A8),
    primaryPressed: Color(0xFF4F5999),
    onPrimary: Color(0xFFFFFFFF),
    primarySoft: Color(0xFFE9EBF6),
    onPrimarySoft: Color(0xFF3F487F),
    track: Color(0xFFECEAE4),
    danger: Color(0xFFAD4540),
    dangerSoft: Color(0xFFF7E1DC),
    catS: ChipColorPair(
      background: Color(0xFFF8E8C6),
      foreground: Color(0xFF785710),
    ),
    catA: ChipColorPair(
      background: Color(0xFFE8E4F6),
      foreground: Color(0xFF4F4390),
    ),
    catB: ChipColorPair(
      background: Color(0xFFDDEBF7),
      foreground: Color(0xFF285A85),
    ),
    catC: ChipColorPair(
      background: Color(0xFFF7E1DC),
      foreground: Color(0xFF8C3F33),
    ),
    catOther: ChipColorPair(
      background: Color(0xFFECEAE4),
      foreground: Color(0xFF55575F),
    ),
    podiumWinner: ChipColorPair(
      background: Color(0xFFF8E8C6),
      foreground: Color(0xFF785710),
    ),
  );

  /// Exact Soft Indigo **dark** palette from the design specification.
  static const AppColorTokens dark = AppColorTokens(
    brightness: Brightness.dark,
    background: Color(0xFF15161C),
    surface: Color(0xFF1E1F28),
    surfaceMuted: Color(0xFF282A35),
    border: Color(0xFF343644),
    textPrimary: Color(0xFFE8E7EE),
    textSecondary: Color(0xFFA5A6B5),
    primary: Color(0xFFA3ACE6),
    primaryPressed: Color(0xFFB9C0EE),
    onPrimary: Color(0xFF181B33),
    primarySoft: Color(0xFF2D3150),
    onPrimarySoft: Color(0xFFCDD2F5),
    track: Color(0xFF343644),
    danger: Color(0xFFE8918B),
    dangerSoft: Color(0xFF43272A),
    catS: ChipColorPair(
      background: Color(0xFF3D321A),
      foreground: Color(0xFFF0D593),
    ),
    catA: ChipColorPair(
      background: Color(0xFF302A4A),
      foreground: Color(0xFFCFC5F2),
    ),
    catB: ChipColorPair(
      background: Color(0xFF1F3346),
      foreground: Color(0xFFB3D3EE),
    ),
    catC: ChipColorPair(
      background: Color(0xFF43272A),
      foreground: Color(0xFFF0BCB3),
    ),
    catOther: ChipColorPair(
      background: Color(0xFF2E303A),
      foreground: Color(0xFFC3C4CE),
    ),
    podiumWinner: ChipColorPair(
      background: Color(0xFF3D321A),
      foreground: Color(0xFFF0D593),
    ),
  );
}
