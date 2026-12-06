// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../constants.dart';
import '../controllers/home_page_controller.dart';
import '../types/home_destination.dart';

/// A sidebar row. It selects [id] in the home content area, or runs [onTap]
/// instead when given. A null [id] is the home feed.
class HomeNavigationTile extends StatelessWidget {
  const HomeNavigationTile({
    required this.id,
    required this.title,
    required this.icon,
    required this.constraints,
    super.key,
    this.onTap,
    this.filled = false,
    this.iconColor,
  });

  final String? id;
  final String title;
  final KurumiIconGlyph icon;
  final BoxConstraints constraints;
  final VoidCallback? onTap;
  final bool filled;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final controller = InheritedHomePageController.of(context);
    final selectedColor = Kurumi.themeOf(context).colorScheme.onSecondary;

    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, current, child) {
        final selected = onTap == null && current == id;

        return KurumiNavigationTile(
          value: selected ? 1 : 0,
          index: 1,
          showIcon:
              constraints.maxWidth > 200 ||
              constraints.maxWidth <= kMinSideBarWidth,
          showTitle: constraints.maxWidth > kMinSideBarWidth,
          selectedIcon: KurumiIcon(
            icon,
            selected: true,
            color: selectedColor,
          ),
          icon: KurumiIcon(
            icon,
            filled: filled,
            color: iconColor ?? (selected ? selectedColor : null),
          ),
          title: Text(
            title,
            softWrap: false,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: selected ? selectedColor : null),
          ),
          onTap: (_) => switch ((onTap, id)) {
            (final VoidCallback onTap, _) => onTap(),
            (null, final String id) => controller.goToDestination(id),
            (null, null) => controller.goHome(),
          },
        );
      },
    );
  }
}

/// Sidebar row for a [HomeDestination]: shows its page in place when it has
/// one, otherwise opens it.
class HomeDestinationNavigationTile extends ConsumerWidget {
  const HomeDestinationNavigationTile({
    required this.destination,
    required this.constraints,
    super.key,
  });

  final HomeDestination destination;
  final BoxConstraints constraints;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return HomeNavigationTile(
      id: destination.id,
      title: destination.label(context),
      icon: destination.icon,
      constraints: constraints,
      filled: destination.filled,
      iconColor: destination.iconColor,
      onTap: destination.page == null
          ? () => destination.open(context, ref)
          : null,
    );
  }
}
