// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

typedef HomeDestinationOpener = void Function(
  BuildContext context,
  WidgetRef ref,
);

/// One entry of the home menu, drawn as a drawer row on narrow windows and a
/// sidebar row on wide ones.
///
/// A destination with a [page] shows it inside the home content area on wide
/// windows; [open] is what the drawer does, and what the sidebar does for a
/// destination without a page, such as Settings.
class HomeDestination {
  const HomeDestination({
    required this.id,
    required this.icon,
    required this.label,
    required this.open,
    this.page,
    this.filled = false,
    this.iconColor,
  });

  /// Stable key: the sidebar selects by it, so hiding one destination never
  /// shifts another.
  final String id;
  final KurumiIconGlyph icon;
  final String Function(BuildContext context) label;
  final HomeDestinationOpener open;
  final WidgetBuilder? page;

  /// Solid icon whatever the state, as with the donate heart.
  final bool filled;
  final Color? iconColor;
}
