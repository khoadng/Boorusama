import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

const _darkBlue = ColorScheme(
  brightness: Brightness.dark,
  surfaceContainerLowest: Color(0xFF13131B),
  surfaceContainerLow: Color(0xFF222433),
  surfaceContainer: Color(0xFF2E2F42),
  surfaceContainerHigh: Color(0xFF353649),
  surfaceContainerHighest: Color(0xFF3D3E52),
  primary: Color(0xFF019AE6),
  onPrimary: Colors.white,
  secondary: Color(0xFF019AE6),
  onSecondary: Colors.white,
  error: Color(0xFFC10105),
  onError: Color(0xFFDCDCDC),
  surface: Color(0xFF1F1E2D),
  onSurface: Colors.white,
  outline: Color(0xFFA0A0A0),
  outlineVariant: Color(0xFF3C3C3C),
);

// A saved custom theme that only provides one surface tier.
const _darkGreen = ColorScheme(
  brightness: Brightness.dark,
  surfaceContainer: Color(0xFF384237),
  primary: Color(0xFFA9D6A9),
  onPrimary: Colors.black,
  secondary: Color(0xFFA9D6A9),
  onSecondary: Colors.black,
  error: Color(0xFFC10105),
  onError: Colors.white,
  surface: Color(0xFF262C25),
  onSurface: Colors.white,
  outline: Color(0xFFB1E0B1),
  outlineVariant: Color(0xFF3C3C3C),
);

void main() {
  final schemes = [
    (name: 'midnight', scheme: KurumiColorSchemes.amoledDark),
    (name: 'light', scheme: KurumiColorSchemes.light),
    (name: 'custom dark blue', scheme: _darkBlue),
    (name: 'custom theme with one surface tier', scheme: _darkGreen),
    (
      name: 'custom theme with low-contrast accent and error',
      scheme: KurumiColorSchemes.amoledDark.copyWith(
        primary: const Color(0xFF202060),
        onPrimary: const Color(0xFF252565),
        outline: const Color(0xFF303030),
        error: const Color(0xFF400000),
      ),
    ),
  ];

  // Rounding to 8-bit channels can land a hair under the target.
  const slack = 0.01;

  for (final c in schemes) {
    test('text and icon roles stay readable on their backgrounds in the '
        '${c.name} theme', () {
      final colors = KurumiSemanticColors.fromColorScheme(c.scheme);
      final chip = colors.category(c.scheme.primary);

      for (final (fg, bg, target) in [
        (colors.contentSecondary, colors.surface2, 4.5),
        (colors.accentText, colors.surface, 4.5),
        (colors.dangerText, colors.surface, 4.5),
        (colors.warning, colors.surface2, 4.5),
        (colors.success, colors.surface2, 4.5),
        (chip.foreground, chip.background, 4.5),
        (colors.onAccent, colors.accent, 3.0),
      ]) {
        expect(
          kurumiContrastRatio(fg, bg),
          greaterThanOrEqualTo(target - slack),
        );
      }
    });
  }
}
