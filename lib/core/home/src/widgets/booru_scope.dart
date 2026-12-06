// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:multi_split_view/multi_split_view.dart';

// Project imports:
import '../../../../foundation/display.dart';
import '../../../../foundation/platform.dart';
import '../../../cache/providers.dart';
import '../../../configs/manage/widgets.dart';
import '../../../settings/providers.dart';
import '../../constants.dart';
import '../controllers/home_page_controller.dart';
import '../types/home_destination.dart';
import 'side_bar_menu.dart';

const double _kDefaultMenuSize = 220;
const kMenuWidthCacheKey = 'menu_width';

class BooruScope extends ConsumerStatefulWidget {
  const BooruScope({
    required this.controller,
    required this.menu,
    required this.content,
    required this.destinations,
    required this.menuWidth,
    super.key,
  });

  final HomePageController controller;
  final Widget menu;
  final Widget content;

  final double? menuWidth;

  final List<HomeDestination> destinations;

  @override
  ConsumerState<BooruScope> createState() => _BooruScopeState();
}

class _BooruScopeState extends ConsumerState<BooruScope> {
  late MultiSplitViewController splitController;

  bool get isDesktop => context.isLargeScreen;

  @override
  void initState() {
    super.initState();

    menuWidth.addListener(saveWidthToCache);

    widget.controller.addHandler(_onSidebarStateChanged);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    splitController = MultiSplitViewController(
      areas: [
        if (isDesktop)
          Area(
            id: 'menu',
            data: 'menu',
            min: kMinSideBarWidth,
            max: kMaxSideBarWidth,
            size: widget.menuWidth ?? _kDefaultMenuSize,
          ),
        Area(
          id: 'content',
          data: 'content',
        ),
      ],
    );
    _syncSidebarOpen();
  }

  void _onSidebarStateChanged(bool open) {
    if (!isDesktop) return;

    if (open) {
      _setDefaultSplit();
    } else {
      _setMinSplit();
    }
  }

  void _syncSidebarOpen() {
    if (!isDesktop) return;

    widget.controller.syncMenuOpen(menuWidth.value > kMinSideBarWidth);
  }

  void saveWidthToCache() {
    _syncSidebarOpen();
    WidgetsBinding.instance.addPostFrameCallback((timeStamp) {
      ref
          .read(miscDataProvider(kMenuWidthCacheKey).notifier)
          .put(menuWidth.value.toString());
    });
  }

  @override
  void dispose() {
    menuWidth.removeListener(saveWidthToCache);
    splitController.dispose();
    menuWidth.dispose();
    widget.controller.removeHandler(_onSidebarStateChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final isDesktopPlatform = ref.watch(appPlatformProvider).isDesktop;

    final swipeArea = ref.watch(
      settingsProvider.select(
        (value) => value.swipeAreaToOpenSidebarPercentage,
      ),
    );

    final position = ref.watch(
      settingsProvider.select((value) => value.booruConfigSelectorPosition),
    );

    return Scaffold(
      key: widget.controller.scaffoldKey,
      bottomNavigationBar: !isDesktop && position.isBottom
          ? const BooruSelectorWithBottomPadding()
          : null,
      drawer: !isDesktop
          ? SideBarMenu(
              width: 300,
              padding: EdgeInsets.zero,
              destinations: widget.destinations,
            )
          : null,
      onDrawerChanged: widget.controller.syncMenuOpen,
      backgroundColor: colorScheme.surface,
      resizeToAvoidBottomInset: false,
      drawerEdgeDragWidth: _calculateDrawerEdgeDragWidth(context, swipeArea),
      body: MultiSplitViewTheme(
        data: MultiSplitViewThemeData(
          dividerThickness: !isDesktopPlatform
              ? Screen.of(context).size != ScreenSize.small
                    ? 24
                    : 16
              : 4,
          dividerPainter: isDesktopPlatform
              ? DividerPainters.background(
                  animationEnabled: false,
                  color: colorScheme.surface,
                  highlightedColor: colorScheme.primary,
                )
              : DividerPainters.grooved1(
                  animationDuration: const Duration(milliseconds: 150),
                  color: colorScheme.onSurface,
                  thickness: Screen.of(context).size != ScreenSize.small
                      ? 6
                      : 3,
                  size: 75,
                  highlightedColor: colorScheme.primary,
                ),
        ),
        child: MultiSplitView(
          controller: splitController,
          onDividerDoubleTap: (divider) {
            setState(() {
              final width = menuWidth.value;

              if (width == kMinSideBarWidth) {
                _setDefaultSplit();
              } else if (width <= _kDefaultMenuSize) {
                _setMinSplit();
              } else {
                _setDefaultSplit();
              }
            });
          },
          builder: (context, area) => isDesktop
              ? switch (area.data) {
                  'menu' => LayoutBuilder(
                    builder: (_, c) {
                      // no need to set state here, just a quick hack to get the current width of the menu
                      menuWidth.value = c.maxWidth;

                      return KurumiFocusPane(child: widget.menu);
                    },
                  ),
                  'content' => KurumiFocusPane(child: widget.content),
                  _ => const SizedBox.shrink(),
                }
              : switch (area.data) {
                  // Same wrapper as the large layout so resizing keeps the
                  // content's state, including the grid an open viewer uses.
                  'content' => KurumiFocusPane(child: widget.content),
                  _ => const SizedBox.shrink(),
                },
        ),
      ),
    );
  }

  void _setMinSplit() {
    splitController.areas = [
      Area(
        id: 'menu',
        data: 'menu',
        min: kMinSideBarWidth,
        max: kMaxSideBarWidth,
        size: kMinSideBarWidth,
      ),
      Area(
        id: 'content',
        data: 'content',
      ),
    ];
  }

  void _setDefaultSplit() {
    splitController.areas = [
      Area(
        id: 'menu',
        data: 'menu',
        min: kMinSideBarWidth,
        max: kMaxSideBarWidth,
        size: _kDefaultMenuSize,
      ),
      Area(
        id: 'content',
        data: 'content',
      ),
    ];
  }

  late final menuWidth = ValueNotifier(widget.menuWidth ?? _kDefaultMenuSize);
}

class BooruSelectorWithBottomPadding extends ConsumerWidget {
  const BooruSelectorWithBottomPadding({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hideLabel = ref.watch(
      settingsProvider.select(
        (value) => value.booruConfigLabelVisibility.hideBooruConfigLabel,
      ),
    );

    return Container(
      color: Colors.transparent,
      height: kBottomNavigationBarHeight - (hideLabel ? 4 : -8),
      margin: EdgeInsets.only(
        bottom: MediaQuery.paddingOf(context).bottom,
      ),
      child: const BooruSelector(
        direction: Axis.horizontal,
      ),
    );
  }
}

double? _calculateDrawerEdgeDragWidth(
  BuildContext context,
  int areaPercentage,
) {
  const minValue = 20.0;
  final screenWidth = MediaQuery.widthOf(context);
  final value = (areaPercentage / 100).clamp(0.05, 1);
  final width = screenWidth * value;

  // if the width is less than the minimum value, return the minimum value
  return width < minValue ? minValue : width;
}
