import 'package:material_ui/material_ui.dart';

/// The spacing scale. Use these for padding, gaps and margins.
abstract final class KurumiSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;

  /// Horizontal page padding on phones.
  static const double gutter = lg;
}

/// Corner radii, named by size. Pick by what is being drawn:
/// [xs] badges and code, [sm] tag chips, inputs, thumbnails and cards,
/// [md] dialogs, info boxes and choice cards, [lg] sheet top corners,
/// [full] buttons, filter chips, FABs and avatars.
abstract final class KurumiRadius {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double full = 999;
}

/// [KurumiRadius] values as ready-made [BorderRadius]es.
abstract final class KurumiBorderRadius {
  static const xs = BorderRadius.all(Radius.circular(KurumiRadius.xs));
  static const sm = BorderRadius.all(Radius.circular(KurumiRadius.sm));
  static const md = BorderRadius.all(Radius.circular(KurumiRadius.md));
  static const lg = BorderRadius.all(Radius.circular(KurumiRadius.lg));
  static const full = BorderRadius.all(Radius.circular(KurumiRadius.full));

  /// Top corners of bottom sheets.
  static const sheet = BorderRadius.vertical(
    top: Radius.circular(KurumiRadius.lg),
  );
}

/// Icon sizes.
abstract final class KurumiIconSize {
  /// App bars, buttons, sheet rows.
  static const double standard = 24;

  /// Dense rows, info boxes, chevrons, popup menu rows.
  static const double dense = 20;

  /// Icons inline with text and remove buttons on chips.
  static const double inline = 16;
}
