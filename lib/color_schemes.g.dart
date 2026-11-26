import 'package:flutter/material.dart';
import 'package:dynamic_color/dynamic_color.dart';
import 'package:finamp/services/finamp_settings_helper.dart';

const jellyfinBlueColor = Color(0xFF00A4DC);
const jellyfinPurpleColor = Color(0xFFAA5CC3);

const lightColorScheme = ColorScheme(
  brightness: Brightness.light,
  // Primary
  primary: Color(0xFF00668A),
  onPrimary: Color(0xFFFFFFFF),
  primaryContainer: Color(0xFFC4E8FF),
  onPrimaryContainer: Color(0xFF001E2C),
  // Secondary
  secondary: Color(0xFF406374),
  onSecondary: Color(0xFFFFFFFF),
  secondaryContainer: Color(0xFFCCE8F8),
  onSecondaryContainer: Color(0xFF1B333F),
  // Tertiary
  tertiary: Color(0xFF893DA2),
  onTertiary: Color(0xFFFFFFFF),
  tertiaryContainer: Color(0xFFFAD7FF),
  onTertiaryContainer: Color(0xFF330044),
  // Error
  error: Color(0xFFBA1A1A),
  errorContainer: Color(0xFFFFDAD6),
  onError: Color(0xFFFFFFFF),
  onErrorContainer: Color(0xFF410002),
  // Background & Surface
  background: Color(0xFFFCFDFE),
  onBackground: Color(0xFF191C1E),
  surface: Color(0xFFFCFDFE),
  surfaceContainerHighest: Color(0xFFFCFCFE),
  onSurface: Color(0xFF191C1E),
  surfaceVariant: Color(0xFFDDE4E8),
  onSurfaceVariant: Color(0xFF41484D),
  // Other colors
  outline: Color(0xFF727A7F),
  onInverseSurface: Color(0xFFF0F1F3),
  inverseSurface: Color(0xFF2E3133),
  inversePrimary: Color(0xFF7BD0FF),
  shadow: Color(0xFF000000),
  surfaceTint: Color(0xFF00668A),
  outlineVariant: Color(0xFFC0C7CD),
  scrim: Color(0xFF000000),
);

const darkColorScheme = ColorScheme(
  brightness: Brightness.dark,
  // Primary
  primary: Color(0xFF1DB954),
  onPrimary: Color(0xFF003910),
  primaryContainer: Color(0xFF00531C),
  onPrimaryContainer: Color(0xFF8CF7A1),
  // Secondary
  secondary: Color(0xFF8BD89A),
  onSecondary: Color(0xFF00391A),
  secondaryContainer: Color(0xFF005326),
  onSecondaryContainer: Color(0xFFA6F5B3),
  // Tertiary
  tertiary: Color(0xFFC979E2),
  onTertiary: Color(0xFF3D0050),
  tertiaryContainer: Color(0xFF762A90),
  onTertiaryContainer: Color(0xFFFAD7FF),
  // Error
  error: Color(0xFFFFB4AB),
  errorContainer: Color(0xFF93000A),
  onError: Color(0xFF690005),
  onErrorContainer: Color(0xFFFFDAD6),
  // Background & Surface
  background: Color(0xFF121212),
  onBackground: Color(0xFFE1E2E5),
  surface: Color(0xFF121212),
  surfaceContainerHighest: Color(0xFF282828),
  onSurface: Color(0xFFE1E2E5),
  surfaceVariant: Color(0xFF333A3E),
  onSurfaceVariant: Color(0xFFC0C7CD),
  // Other colors
  outline: Color(0xFF80878C),
  onInverseSurface: Color(0xFF191C1E),
  inverseSurface: Color(0xFFE1E2E5),
  inversePrimary: Color(0xFF00668A),
  shadow: Color(0xFF000000),
  surfaceTint: Color(0xFF7BD0FF),
  outlineVariant: Color(0xFF41484D),
  scrim: Color(0xFF000000),
);

/// If [color] is provided -> returns a generated color scheme
/// otherwise falls back to default color schemes
/// [lightColorScheme] or [darkColorScheme]
ColorScheme getColorScheme(Color? color, Brightness brightness, bool amoledTheme) {
  ColorScheme scheme = brightness == Brightness.dark ? darkColorScheme : lightColorScheme;

  if (color != null) {
    scheme = ColorScheme.fromSeed(
      seedColor: color,
      brightness: brightness,
      dynamicSchemeVariant: DynamicSchemeVariant.fidelity,
    );
  }

  // Accent colors should affect controls and highlights, never tint the dark
  // app background and surfaces. Keep these neutral regardless of the seed.
  if (brightness == Brightness.dark) {
    scheme = scheme.copyWith(
      background: const Color(0xFF121212),
      surface: const Color(0xFF121212),
      surfaceContainerLowest: const Color(0xFF0D0D0D),
      surfaceContainerLow: const Color(0xFF171717),
      surfaceContainer: const Color(0xFF1E1E1E),
      surfaceContainerHigh: const Color(0xFF242424),
      surfaceContainerHighest: const Color(0xFF282828),
      surfaceVariant: const Color(0xFF333333),
    );
  }

  if (amoledTheme && brightness == Brightness.dark) {
    scheme = scheme.copyWith(
      background: const Color(0xFF000000),
      surface: const Color(0xFF000000),
      surfaceContainerLowest: const Color(0xFF000000),
      surfaceContainerLow: const Color(0xFF000000),
      surfaceContainer: const Color(0xFF000000),
      surfaceContainerHigh: const Color(0xFF000000),
      surfaceContainerHighest: const Color(0xFF000000),
      surfaceVariant: const Color(0xFF000000),
    );
  }

  return scheme;
}

extension WarningColorScheme on ColorScheme {
  bool get _isLightMode => brightness == Brightness.light;

  Color get warning => _isLightMode ? const Color(0xFFE4572E) : Color(0xFFFFC759);
}
