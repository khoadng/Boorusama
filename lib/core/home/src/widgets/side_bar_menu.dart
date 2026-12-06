// Dart imports:
import 'dart:math';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../configs/config/providers.dart';
import '../../../configs/manage/widgets.dart';
import '../../../settings/providers.dart';
import '../../constants.dart';
import '../types/home_destination.dart';
import 'core_home_destinations.dart';
import 'side_menu_tile.dart';

class SideBarMenu extends ConsumerWidget {
  const SideBarMenu({
    super.key,
    this.width,
    this.destinations,
    this.padding,
  });

  final double? width;
  final EdgeInsets? padding;

  /// The booru's own entries. Null when no booru is open, which leaves only
  /// the shared entries.
  final List<HomeDestination>? destinations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final position = ref.watch(
      settingsProvider.select((value) => value.booruConfigSelectorPosition),
    );
    final theme = Kurumi.themeOf(context);
    final colorScheme = theme.colorScheme;
    final viewPadding = MediaQuery.viewPaddingOf(context);
    final hasConfigs = ref.watch(hasBooruConfigsProvider);
    final library = ref.watch(homeLibraryDestinationsProvider);
    final footer = ref.watch(homeFooterDestinationsProvider);

    return Container(
      color: colorScheme.surfaceContainerLow,
      constraints: BoxConstraints.expand(
        width: min(MediaQuery.sizeOf(context).width * 0.85, 400),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (position.isSide)
            ColoredBox(
              color: colorScheme.surface,
              child: const SafeArea(
                bottom: false,
                child: BooruSelector(),
              ),
            ),
          VerticalDivider(
            color: colorScheme.outlineVariant,
            thickness: 0.25,
            width: 1,
          ),
          Expanded(
            child: ColoredBox(
              color: colorScheme.surfaceContainerLow,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (destinations != null)
                      SizedBox(
                        height: viewPadding.top,
                      )
                    else
                      const SizedBox(height: 28),
                    if (hasConfigs)
                      const Padding(
                        padding: EdgeInsets.symmetric(horizontal: 8),
                        child: CurrentBooruTile(
                          minWidth: kMinSideBarWidth,
                        ),
                      )
                    else
                      const SizedBox(
                        height: 24,
                      ),
                    if (destinations case final destinations?
                        when destinations.isNotEmpty) ...[
                      for (final d in destinations) _DrawerTile(destination: d),
                      const Divider(thickness: 0.75),
                    ],
                    for (final d in library) _DrawerTile(destination: d),
                    const Divider(thickness: 0.75),
                    for (final d in footer) _DrawerTile(destination: d),
                    SizedBox(
                      height: viewPadding.bottom + 12,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DrawerTile extends ConsumerWidget {
  const _DrawerTile({required this.destination});

  final HomeDestination destination;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: SideMenuTile(
        icon: KurumiIcon(
          destination.icon,
          filled: destination.filled,
          color: destination.iconColor,
        ),
        title: Text(destination.label(context)),
        onTap: () => destination.open(context, ref),
      ),
    );
  }
}
