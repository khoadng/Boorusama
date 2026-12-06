import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'platform.dart';

/// Layout class of the window, decided by width alone on every platform.
enum KurumiWindowClass {
  /// Phone layout: drawer, bottom bars, bottom sheets.
  compact,

  /// Collapsed sidebar; sheets become centered dialogs.
  medium,

  /// Full sidebar and a side panel for post details.
  expanded,

  /// Same shell as [expanded] with roomier panels and dialogs.
  large;

  static const double mediumMinWidth = 600;
  static const double expandedMinWidth = 900;
  static const double largeMinWidth = 1400;

  static KurumiWindowClass forWidth(double width) => switch (width) {
    < mediumMinWidth => compact,
    < expandedMinWidth => medium,
    < largeMinWidth => expanded,
    _ => large,
  };

  static KurumiWindowClass of(BuildContext context) =>
      forWidth(MediaQuery.widthOf(context));

  bool get isCompact => this == compact;

  /// True for [expanded] and [large], which share the desktop shell.
  bool get isExpandedOrLarger => index >= expanded.index;

  /// Horizontal padding of the content area.
  double get contentGutter => switch (this) {
    compact || medium => 16,
    expanded || large => 24,
  };

  /// Gap between thumbnails in post grids.
  double get gridGap => switch (this) {
    compact || medium => 4,
    expanded => 6,
    large => 8,
  };

  /// Width of the post details side panel, or null when details are shown
  /// below the media instead.
  double? get sidePanelWidth => switch (this) {
    compact || medium => null,
    expanded => 360,
    large => 400,
  };
}

/// How the user is interacting, independent of window size.
enum KurumiInputMode {
  /// Long-press, 48px menu rows.
  touch,

  /// Mouse or trackpad: hover states, tooltips, right-click, 36px menu rows.
  pointer;

  /// A desktop counts as [pointer] even before the first mouse event, since
  /// Flutter only reports a mouse once it has moved.
  static KurumiInputMode resolve({
    required bool mouseConnected,
    required bool desktopPlatform,
  }) => switch ((mouseConnected, desktopPlatform)) {
    (true, _) || (_, true) => pointer,
    _ => touch,
  };

  /// Reads the current input mode. This is a snapshot: it does not rebuild
  /// when a mouse is plugged in or removed.
  static KurumiInputMode current() => resolve(
    mouseConnected: RendererBinding.instance.mouseTracker.mouseIsConnected,
    desktopPlatform: kurumiIsDesktopPlatform(),
  );

  double get menuRowHeight => switch (this) {
    touch => 48,
    pointer => 36,
  };
}

/// Target thumbnail widths for the post grid size setting.
enum KurumiGridTileSize {
  small(140),
  medium(150),
  large(260);

  const KurumiGridTileSize(this.targetWidth);

  /// Target width in an expanded or larger window.
  final double targetWidth;

  /// Medium windows use smaller tiles so they fit more than two columns.
  double targetWidthFor(KurumiWindowClass windowClass) => switch (windowClass) {
    KurumiWindowClass.medium => targetWidth * 0.8,
    _ => targetWidth,
  };

  /// Column count for a grid [width] wide (content area, without padding),
  /// spaced by the window class's [KurumiWindowClass.gridGap].
  int columnsFor(double width, KurumiWindowClass windowClass) =>
      kurumiGridColumns(
        width,
        targetTileWidth: targetWidthFor(windowClass),
        gap: windowClass.gridGap,
      );
}

/// Picks the column count that keeps tiles closest to [targetTileWidth], so
/// tiles stay about the same size as the window grows. Never fewer than two.
int kurumiGridColumns(
  double width, {
  required double targetTileWidth,
  required double gap,
}) => math.max(2, ((width + gap) / (targetTileWidth + gap)).round());

extension KurumiWindowClassContext on BuildContext {
  KurumiWindowClass get windowClass => KurumiWindowClass.of(this);
}
