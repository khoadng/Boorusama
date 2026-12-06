import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The minimum contrast text roles are raised to.
const kurumiTextContrast = 4.5;

/// Below this contrast, onPrimary is replaced by black or white.
const kurumiOnAccentContrast = 3.0;

/// Raw output of the role derivation, before it is wrapped in public types.
typedef KurumiDerivedRoles = ({
  Color surface,
  Color surface1,
  Color surface2,
  Color surfaceContainerHigh,
  Color surface3,
  Color border,
  Color content,
  Color contentSecondary,
  Color contentDisabled,
  Color accent,
  Color onAccent,
  Color accentText,
  Color danger,
  Color dangerText,
  Color dangerTint,
  Color warning,
  Color warningTint,
  Color success,
  Color successTint,
});

// Status hues have no field in saved themes, so they are fixed and tinted
// over each theme's surfaces like the danger role.
const _warningHue = _Rgb(232, 163, 61);
const _successHue = _Rgb(63, 178, 127);

/// Share of a tag category color mixed over the surface for its chip.
const kurumiCategoryTintAmount = .18;

/// Derives Kurumi's color roles from a saved or generated [ColorScheme].
///
/// All intermediate math happens on unrounded channels so results match the
/// design tooling exactly; colors are only quantized at the end.
KurumiDerivedRoles deriveKurumiRoles(ColorScheme scheme) {
  final s = _Rgb.of(scheme.surface);
  final on = _Rgb.of(scheme.onSurface);

  // Flutter fills unset tiers with the surface color, so a tier equal to the
  // surface was never provided by the theme.
  _Rgb? tier(Color c) => switch (_Rgb.of(c)) {
    final t when t == s => null,
    final t => t,
  };

  final low = tier(scheme.surfaceContainerLow);
  final cont = tier(scheme.surfaceContainer);
  final highest = tier(scheme.surfaceContainerHighest);

  final (s1, s2, s3, rederived) = switch ((low, cont, highest)) {
    (final a?, final b?, final c?)
        when a.contrast(s) <= b.contrast(s) + 1e-9 &&
            b.contrast(s) <= c.contrast(s) + 1e-9 =>
      (a, b, c, false),
    (_, final b?, _) => (s.mix(b, .5), b, b.mix(on, .06), true),
    _ => (s.mix(on, .05), s.mix(on, .09), s.mix(on, .13), true),
  };

  final outline = _Rgb.of(scheme.outline);
  final outlineVariant = _Rgb.of(scheme.outlineVariant);
  final border = switch (outlineVariant.contrast(s)) {
    final c when c < outline.contrast(s) && c > 1.15 => outlineVariant,
    _ => s.mix(on, .14),
  };

  final primary = _Rgb.of(scheme.primary);
  final onPrimary = _Rgb.of(scheme.onPrimary);
  final onAccent = switch (onPrimary.contrast(primary)) {
    >= kurumiOnAccentContrast => onPrimary,
    _ when _Rgb.black.contrast(primary) >= _Rgb.white.contrast(primary) =>
      _Rgb.black,
    _ => _Rgb.white,
  };

  final error = _Rgb.of(scheme.error);

  final high = switch (rederived) {
    true => s2.mix(s3, .5).toColor(),
    false => scheme.surfaceContainerHigh,
  };

  return (
    surface: s.toColor(),
    surface1: s1.toColor(),
    surface2: s2.toColor(),
    surfaceContainerHigh: high,
    surface3: s3.toColor(),
    border: border.toColor(),
    content: on.toColor(),
    contentSecondary: outline.raiseContrast(s2, toward: on).toColor(),
    contentDisabled: s.mix(on, .38).toColor(),
    accent: primary.toColor(),
    onAccent: onAccent.toColor(),
    accentText: primary.raiseContrast(s, toward: on).toColor(),
    danger: error.toColor(),
    dangerText: error.raiseContrast(s, toward: on).toColor(),
    dangerTint: s2.mix(error, .2).toColor(),
    warning: _warningHue.raiseContrast(s2, toward: on).toColor(),
    warningTint: s2.mix(_warningHue, .2).toColor(),
    success: _successHue.raiseContrast(s2, toward: on).toColor(),
    successTint: s2.mix(_successHue, .2).toColor(),
  );
}

/// Background and text of a chip drawn in a tag [category] color over
/// [surface]: the color tinted over the surface, and the color raised to
/// readable contrast against that tint.
({Color background, Color foreground}) deriveKurumiCategoryColors(
  Color category, {
  required Color surface,
  required Color content,
}) {
  final c = _Rgb.of(category);
  final tint = _Rgb.of(surface).mix(c, kurumiCategoryTintAmount);

  return (
    background: tint.toColor(),
    foreground: c.raiseContrast(tint, toward: _Rgb.of(content)).toColor(),
  );
}

/// WCAG contrast ratio between two colors, ignoring alpha.
double kurumiContrastRatio(Color a, Color b) => _Rgb.of(a).contrast(_Rgb.of(b));

@immutable
class _Rgb {
  const _Rgb(this.r, this.g, this.b);

  factory _Rgb.of(Color c) => _Rgb(
    (c.r * 255).roundToDouble(),
    (c.g * 255).roundToDouble(),
    (c.b * 255).roundToDouble(),
  );

  static const black = _Rgb(0, 0, 0);
  static const white = _Rgb(255, 255, 255);

  final double r;
  final double g;
  final double b;

  static double _linear(double v) {
    final c = v / 255;
    return c <= 0.04045
        ? c / 12.92
        : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
  }

  double get luminance =>
      .2126 * _linear(r) + .7152 * _linear(g) + .0722 * _linear(b);

  double contrast(_Rgb other) {
    final (a, b) = (luminance, other.luminance);
    final (hi, lo) = a >= b ? (a, b) : (b, a);
    return (hi + .05) / (lo + .05);
  }

  _Rgb mix(_Rgb other, double t) => _Rgb(
    r + (other.r - r) * t,
    g + (other.g - g) * t,
    b + (other.b - b) * t,
  );

  /// Moves this color toward [toward] in 1% steps until it reaches
  /// [kurumiTextContrast] against [background].
  _Rgb raiseContrast(_Rgb background, {required _Rgb toward}) {
    var t = 0.0;
    var c = this;
    while (c.contrast(background) < kurumiTextContrast && t < 1) {
      t += .01;
      c = mix(toward, t);
    }
    return c;
  }

  Color toColor() => Color.fromARGB(255, _channel(r), _channel(g), _channel(b));

  static int _channel(double v) => v.clamp(0, 255).round();

  @override
  bool operator ==(Object other) =>
      other is _Rgb && other.r == r && other.g == g && other.b == b;

  @override
  int get hashCode => Object.hash(r, g, b);
}
