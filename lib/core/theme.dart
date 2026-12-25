import 'package:flutter/material.dart';

/// Neutral surfaces with a single accent for actions and selection.
ThemeData appTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final scheme =
      ColorScheme.fromSeed(
        seedColor: const Color(0xFF808080),
        brightness: brightness,
        dynamicSchemeVariant: DynamicSchemeVariant.monochrome,
      ).copyWith(
        primary: dark ? const Color(0xFF7FCFB2) : const Color(0xFF1D6B52),
        onPrimary: dark ? const Color(0xFF00382A) : Colors.white,
        primaryContainer: dark
            ? const Color(0xFF1F4A3C)
            : const Color(0xFFD3EBE1),
        onPrimaryContainer: dark
            ? const Color(0xFFD3EBE1)
            : const Color(0xFF0C3428),
        secondaryContainer: dark
            ? const Color(0xFF2E3B36)
            : const Color(0xFFE1E9E5),
        onSecondaryContainer: dark ? Colors.white : Colors.black,
      );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(6));
  return ThemeData(
    colorScheme: scheme,
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: shape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(shape: shape),
    ),
    chipTheme: ChipThemeData(shape: shape),
  );
}

const _seatColors = [
  Color(0xFF4C78A8),
  Color(0xFFB0793A),
  Color(0xFF5B8C5A),
  Color(0xFF9C5B7D),
  Color(0xFF6B6FA8),
  Color(0xFFA8554C),
  Color(0xFF3F8C8C),
  Color(0xFF8A8444),
];

/// The muted marker colour of the player in [seat].
Color seatColor(int seat) => _seatColors[seat % _seatColors.length];
