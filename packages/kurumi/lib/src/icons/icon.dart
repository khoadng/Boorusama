import 'package:flutter/widgets.dart';

import '../theme/dimensions.dart';

/// A glyph from Kurumi's icon set. Pick one from `KurumiIcons` or
/// `KurumiBrandIcons` and draw it with [KurumiIcon].
///
/// Glyphs hide how they are drawn, so the icon set can change (another font,
/// SVGs) without touching call sites.
@immutable
abstract base class KurumiIconGlyph {
  const KurumiIconGlyph();

  Widget build(BuildContext context, KurumiIconStyle style);
}

/// Fully resolved drawing parameters handed to a [KurumiIconGlyph].
@immutable
final class KurumiIconStyle {
  const KurumiIconStyle({
    required this.size,
    required this.selected,
    required this.fill,
    required this.weight,
    required this.opticalSize,
    this.color,
    this.semanticLabel,
  });

  final double size;
  final bool selected;

  /// Null means the ambient [IconTheme] color.
  final Color? color;
  final double fill;
  final double weight;
  final double opticalSize;
  final String? semanticLabel;
}

/// Draws a [KurumiIconGlyph].
///
/// [size] defaults to the ambient [IconTheme] size; use a [KurumiIconSize]
/// value. [color] defaults to the ambient [IconTheme] color.
///
/// [selected] marks an active item (current tab, liked, pinned) and draws its
/// solid variant. [filled] draws an icon solid all the time, by design.
///
/// Fill, weight and optical size are resolved here and nowhere else. Weight
/// and optical size come from the ambient [IconTheme], whose defaults are 400
/// and 48.
class KurumiIcon extends StatelessWidget {
  const KurumiIcon(
    this.glyph, {
    super.key,
    this.selected = false,
    this.filled = false,
    this.size,
    this.color,
    this.semanticLabel,
  });

  static const double defaultWeight = 400;
  static const double defaultOpticalSize = 48;

  final KurumiIconGlyph glyph;
  final bool selected;
  final bool filled;
  final double? size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final theme = IconTheme.of(context);
    final size = this.size ?? theme.size ?? KurumiIconSize.standard;

    return glyph.build(
      context,
      KurumiIconStyle(
        size: size,
        selected: selected,
        color: color,
        fill: switch ((selected, filled)) {
          (true, _) || (_, true) => 1,
          _ => theme.fill ?? 0,
        },
        // The app lowers the weight on some platforms through the theme.
        weight: theme.weight ?? defaultWeight,
        opticalSize: theme.opticalSize ?? defaultOpticalSize,
        semanticLabel: semanticLabel,
      ),
    );
  }
}
