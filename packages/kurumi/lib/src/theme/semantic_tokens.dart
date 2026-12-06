import 'package:equatable/equatable.dart';
import 'package:material_ui/material_ui.dart';

import 'color_derivation.dart';

/// Semantic color roles for Kurumi components.
///
/// Every role is computed at runtime from the theme's [ColorScheme], so saved
/// and built-in palettes keep their format and still share one structure.
/// Widgets should read these roles instead of raw [ColorScheme] fields.
@immutable
class KurumiSemanticColors with Equatable {
  const KurumiSemanticColors({
    required this.surface,
    required this.surface1,
    required this.surface2,
    required this.surface3,
    required this.border,
    required this.content,
    required this.contentSecondary,
    required this.contentDisabled,
    required this.accent,
    required this.onAccent,
    required this.accentText,
    required this.danger,
    required this.dangerText,
    required this.dangerTint,
    required this.warning,
    required this.warningTint,
    required this.success,
    required this.successTint,
    this.overlay = const Color(0x7F000000),
    this.onOverlay = Colors.white,
    this.overlayDim = const Color(0x7F000000),
    this.onOverlayDim = Colors.white70,
  });

  factory KurumiSemanticColors.fromColorScheme(
    ColorScheme scheme, {
    Color surfaceContainerOverlay = const Color(0x7F000000),
    Color onSurfaceContainerOverlay = Colors.white,
    Color surfaceContainerOverlayDim = const Color(0x7F000000),
    Color onSurfaceContainerOverlayDim = Colors.white70,
  }) {
    final roles = deriveKurumiRoles(scheme);

    return KurumiSemanticColors(
      surface: roles.surface,
      surface1: roles.surface1,
      surface2: roles.surface2,
      surface3: roles.surface3,
      border: roles.border,
      content: roles.content,
      contentSecondary: roles.contentSecondary,
      contentDisabled: roles.contentDisabled,
      accent: roles.accent,
      onAccent: roles.onAccent,
      accentText: roles.accentText,
      danger: roles.danger,
      dangerText: roles.dangerText,
      dangerTint: roles.dangerTint,
      warning: roles.warning,
      warningTint: roles.warningTint,
      success: roles.success,
      successTint: roles.successTint,
      overlay: surfaceContainerOverlay,
      onOverlay: onSurfaceContainerOverlay,
      overlayDim: surfaceContainerOverlayDim,
      onOverlayDim: onSurfaceContainerOverlayDim,
    );
  }

  factory KurumiSemanticColors.fromMaterial(
    ThemeData theme, {
    Color surfaceContainerOverlay = const Color(0x7F000000),
    Color onSurfaceContainerOverlay = Colors.white,
    Color surfaceContainerOverlayDim = const Color(0x7F000000),
    Color onSurfaceContainerOverlayDim = Colors.white70,
  }) => KurumiSemanticColors.fromColorScheme(
    theme.colorScheme,
    surfaceContainerOverlay: surfaceContainerOverlay,
    onSurfaceContainerOverlay: onSurfaceContainerOverlay,
    surfaceContainerOverlayDim: surfaceContainerOverlayDim,
    onSurfaceContainerOverlayDim: onSurfaceContainerOverlayDim,
  );

  /// Page background.
  final Color surface;

  /// Search fields and grouped areas.
  final Color surface1;

  /// Cards, sheets, dialogs, inputs and popup menus.
  final Color surface2;

  /// Pressed, selected and nested surfaces; tonal buttons; query chips.
  final Color surface3;

  /// 1px dividers and outlines.
  final Color border;

  /// Primary text and icons.
  final Color content;

  /// Subtitles, captions, group labels and trailing values.
  final Color contentSecondary;

  /// Disabled text and icons, drag handles.
  final Color contentDisabled;

  /// Filled main action, active indicators, focus ring.
  final Color accent;

  /// Text and icons on [accent].
  final Color onAccent;

  /// Accent-colored text on page surfaces: text buttons and links.
  final Color accentText;

  /// Filled destructive action.
  final Color danger;

  /// Destructive text on page surfaces.
  final Color dangerText;

  /// Background of error info boxes.
  final Color dangerTint;

  /// Icons and actions of warning info boxes.
  final Color warning;

  /// Background of warning info boxes.
  final Color warningTint;

  /// Icons and actions of success info boxes.
  final Color success;

  /// Background of success info boxes.
  final Color successTint;

  /// Scrim behind controls drawn over media.
  final Color overlay;
  final Color onOverlay;
  final Color overlayDim;
  final Color onOverlayDim;

  /// Laid over a row, item or chip under the pointer.
  Color get hover => content.withValues(alpha: .06);

  /// Laid over a control while it is pressed.
  Color get pressed => content.withValues(alpha: .12);

  /// Dims the page behind dialogs and sheets.
  Color get scrim => const Color(0x99000000);

  /// Chip colors for a tag [category] color: tinted background and readable
  /// text, for any theme.
  ({Color background, Color foreground}) category(Color category) =>
      deriveKurumiCategoryColors(category, surface: surface, content: content);

  @override
  List<Object?> get props => [
    surface,
    surface1,
    surface2,
    surface3,
    border,
    content,
    contentSecondary,
    contentDisabled,
    accent,
    onAccent,
    accentText,
    danger,
    dangerText,
    dangerTint,
    warning,
    warningTint,
    success,
    successTint,
    overlay,
    onOverlay,
    overlayDim,
    onOverlayDim,
  ];
}

extension KurumiColorSchemeRoles on ColorScheme {
  /// Writes Kurumi's derived roles back into this scheme so stock Material
  /// widgets render with the same colors as Kurumi widgets.
  ///
  /// Idempotent: deriving roles from the result yields the same roles.
  ColorScheme withKurumiRoles() {
    final roles = deriveKurumiRoles(this);

    return copyWith(
      surfaceContainerLow: roles.surface1,
      surfaceContainer: roles.surface2,
      surfaceContainerHigh: roles.surfaceContainerHigh,
      surfaceContainerHighest: roles.surface3,
      onSurfaceVariant: roles.contentSecondary,
      primaryContainer: roles.surface3,
      onPrimaryContainer: roles.content,
      secondaryContainer: roles.surface3,
      onSecondaryContainer: roles.content,
      errorContainer: roles.dangerTint,
      onErrorContainer: roles.content,
    );
  }
}
