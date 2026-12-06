// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

typedef HomeDestinationOpener = void Function(
  BuildContext context,
  WidgetRef ref,
);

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

  final String id;
  final KurumiIconGlyph icon;
  final String Function(BuildContext context) label;
  final HomeDestinationOpener open;
  final WidgetBuilder? page;

  final bool filled;
  final Color? iconColor;
}
