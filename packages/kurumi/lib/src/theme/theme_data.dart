import 'package:material_ui/material_ui.dart';

import 'extended_color_scheme.dart';
import 'semantic_tokens.dart';
import 'text_styles.dart';

@immutable
class KurumiThemeData {
  const KurumiThemeData({
    required this.materialTheme,
    required this.semanticColors,
    required this.textStyles,
  });

  factory KurumiThemeData.fromMaterial(
    ThemeData theme, {
    KurumiExtendedColorScheme? extendedColorScheme,
    Color? surfaceContainerOverlay,
    Color? onSurfaceContainerOverlay,
    Color? surfaceContainerOverlayDim,
    Color? onSurfaceContainerOverlayDim,
  }) {
    final extension =
        extendedColorScheme ?? theme.extension<KurumiExtendedColorScheme>();

    final colors = KurumiSemanticColors.fromMaterial(
      theme,
      surfaceContainerOverlay:
          surfaceContainerOverlay ??
          extension?.surfaceContainerOverlay ??
          const Color(0x7F000000),
      onSurfaceContainerOverlay:
          onSurfaceContainerOverlay ??
          extension?.onSurfaceContainerOverlay ??
          Colors.white,
      surfaceContainerOverlayDim:
          surfaceContainerOverlayDim ??
          extension?.surfaceContainerOverlayDim ??
          const Color(0x7F000000),
      onSurfaceContainerOverlayDim:
          onSurfaceContainerOverlayDim ??
          extension?.onSurfaceContainerOverlayDim ??
          Colors.white70,
    );

    return KurumiThemeData(
      materialTheme: theme,
      semanticColors: colors,
      textStyles: KurumiTextStyles.fromColors(colors),
    );
  }

  final ThemeData materialTheme;

  /// Color roles derived from [materialTheme]'s color scheme.
  final KurumiSemanticColors semanticColors;

  /// Text roles colored from [semanticColors].
  final KurumiTextStyles textStyles;

  ThemeData toMaterialTheme() => materialTheme;
}
