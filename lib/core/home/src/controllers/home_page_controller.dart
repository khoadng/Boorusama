// Package imports:
import 'package:kurumi/material.dart';

typedef HomePageControllerOpenHandler = void Function(bool open);

/// Holds the id of the destination shown in the home content area, or null
/// for the home feed itself.
class HomePageController extends ValueNotifier<String?> {
  HomePageController({
    required this.scaffoldKey,
  }) : super(null) {
    _isMenuOpen = scaffoldKey.currentState?.isDrawerOpen ?? false;
  }

  final GlobalKey<ScaffoldState> scaffoldKey;

  final List<HomePageControllerOpenHandler> handlers = [];

  var _isMenuOpen = false;

  void goToDestination(String id) {
    value = id;
  }

  void goHome() {
    value = null;
  }

  void addHandler(HomePageControllerOpenHandler handler) {
    handlers.add(handler);
  }

  void removeHandler(HomePageControllerOpenHandler handler) {
    handlers.remove(handler);
  }

  /// Records a menu change made without this controller, such as a dragged
  /// sidebar or a swiped drawer, so the next toggle goes the right way.
  void syncMenuOpen(bool open) {
    _isMenuOpen = open;
  }

  void toggleMenu() {
    if (_isMenuOpen) {
      closeMenu();
    } else {
      openMenu();
    }
  }

  void openMenu() {
    scaffoldKey.currentState?.openDrawer();
    _isMenuOpen = true;

    for (final handler in handlers) {
      handler(true);
    }
  }

  void closeMenu() {
    scaffoldKey.currentState?.closeDrawer();
    _isMenuOpen = false;

    for (final handler in handlers) {
      handler(false);
    }
  }
}

class InheritedHomePageController extends InheritedWidget {
  const InheritedHomePageController({
    required this.controller,
    required super.child,
    super.key,
  });

  final HomePageController controller;

  static HomePageController of(BuildContext context) {
    final result = context
        .dependOnInheritedWidgetOfExactType<InheritedHomePageController>();

    return result!.controller;
  }

  static HomePageController? maybeOf(BuildContext context) {
    final result = context
        .dependOnInheritedWidgetOfExactType<InheritedHomePageController>();

    return result?.controller;
  }

  @override
  bool updateShouldNotify(InheritedHomePageController oldWidget) {
    return oldWidget.controller != controller;
  }
}
