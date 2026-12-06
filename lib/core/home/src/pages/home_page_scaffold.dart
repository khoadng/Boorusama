// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../boorus/engine/providers.dart';
import '../../../cache/providers.dart';
import '../../../configs/config/providers.dart';
import '../../../configs/manage/widgets.dart';
import '../../constants.dart';
import '../controllers/home_page_controller.dart';
import '../types/home_destination.dart';
import '../widgets/booru_scope.dart';
import '../widgets/core_home_destinations.dart';
import '../widgets/destination_stack.dart';
import '../widgets/home_navigation_tile.dart';
import '../widgets/sidebar_keyboard_listener.dart';

class HomePageScaffold extends ConsumerStatefulWidget {
  const HomePageScaffold({
    super.key,
    this.destinations = const [],
  });

  /// The booru's own menu entries, listed before the shared ones.
  final List<HomeDestination> destinations;

  @override
  ConsumerState<HomePageScaffold> createState() => _HomePageScaffoldState();
}

class _HomePageScaffoldState extends ConsumerState<HomePageScaffold> {
  final scaffoldKey = GlobalKey<ScaffoldState>();
  late final controller = HomePageController(scaffoldKey: scaffoldKey);

  @override
  void dispose() {
    super.dispose();
    controller.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return InheritedHomePageController(
      controller: controller,
      child: HomePageSidebarKeyboardListener(
        controller: controller,
        child: Builder(
          builder: (context) {
            final menuWidth = ref.watch(miscDataProvider(kMenuWidthCacheKey));

            return BooruScope(
              controller: controller,
              menu: HomeSideMenu(destinations: widget.destinations),
              content: HomeContent(destinations: widget.destinations),
              destinations: widget.destinations,
              menuWidth: double.tryParse(menuWidth),
            );
          },
        ),
      ),
    );
  }
}

const _kHomeId = '';

class HomeContent extends ConsumerWidget {
  const HomeContent({
    required this.destinations,
    super.key,
  });

  final List<HomeDestination> destinations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = InheritedHomePageController.of(context);
    final pages = [
      ...destinations,
      ...ref.watch(homeLibraryDestinationsProvider),
    ].where((d) => d.page != null).toList();

    return ValueListenableBuilder(
      valueListenable: controller,
      builder: (context, selectedId, child) {
        final selected = pages.indexWhere((d) => d.id == selectedId);

        return Column(
          children: [
            if (!context.isLargeScreen && selected >= 0)
              SafeArea(
                child: Row(
                  children: [
                    BackButton(onPressed: controller.goHome),
                  ],
                ),
              ),
            Expanded(
              child: DestinationStack(
                selected: selected >= 0 ? pages[selected].id : _kHomeId,
                pages: {
                  _kHomeId: (_) => const CustomHomePage(),
                  for (final d in pages) d.id: d.page!,
                },
              ),
            ),
          ],
        );
      },
    );
  }
}

class HomeSideMenu extends ConsumerWidget {
  const HomeSideMenu({
    required this.destinations,
    super.key,
  });

  final List<HomeDestination> destinations;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Kurumi.themeOf(context);
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final library = ref.watch(homeLibraryDestinationsProvider);
    final footer = ref.watch(homeFooterDestinationsProvider);

    return context.isLargeScreen
        ? SafeArea(
            bottom: false,
            left: false,
            right: false,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerLow,
                border: Border(
                  right: BorderSide(
                    color: colorScheme.hintColor,
                    width: 0.25,
                  ),
                ),
              ),
              child: Column(
                children: [
                  const CurrentBooruTile(minWidth: kMinSideBarWidth),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (_, constraints) => SingleChildScrollView(
                        child: Theme(
                          data: theme.copyWith(
                            iconTheme: theme.iconTheme.copyWith(size: 20),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const SizedBox(height: 8),
                              HomeNavigationTile(
                                id: null,
                                constraints: constraints,
                                icon: KurumiIcons.dashboard,
                                title: context.t.sideMenu.home,
                              ),
                              for (final d in destinations)
                                HomeDestinationNavigationTile(
                                  destination: d,
                                  constraints: constraints,
                                ),
                              const Divider(),
                              for (final d in library)
                                HomeDestinationNavigationTile(
                                  destination: d,
                                  constraints: constraints,
                                ),
                              const Divider(),
                              for (final d in footer)
                                HomeDestinationNavigationTile(
                                  destination: d,
                                  constraints: constraints,
                                ),
                              const SizedBox(height: 8),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          )
        : const SizedBox.shrink();
  }
}

class CustomHomePage extends ConsumerWidget {
  const CustomHomePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final customHome = ref
        .watch(booruBuilderProvider(ref.watchConfigAuth))
        ?.homeViewBuilder;

    return customHome != null
        ? customHome(context)
        : const Scaffold(
            body: Center(child: Text('No home view builder found')),
          );
  }
}
