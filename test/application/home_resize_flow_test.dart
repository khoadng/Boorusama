// Flutter imports:
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/home/src/pages/home_page_scaffold.dart';
import 'package:boorusama/core/search/search/src/widgets/desktop_search_bar.dart';

import 'support/app_flow_finders.dart';
import 'support/headless_app_harness.dart';
import 'support/keyboard_flow_driver.dart' show kDesktopViewport;

const _kNarrowerDesktop = Size(1100, 760);

void main() {
  testWidgets(
    'the sidebar keeps the width it was dragged to when the window is resized',
    (tester) async {
      final app = await _HomeApp.mount(tester);
      final before = app.sidebarWidth();

      await app.dragSidebarEdge(60);
      final dragged = app.sidebarWidth();
      expect(dragged, greaterThan(before));

      await app.resize(_kNarrowerDesktop);

      expect(app.sidebarWidth(), dragged);
    },
  );

  testWidgets(
    'a sidebar collapsed with the shortcut stays collapsed when the window '
    'is resized',
    (tester) async {
      final app = await _HomeApp.mount(tester);
      final expanded = app.sidebarWidth();

      await app.toggleSidebar();
      final collapsed = app.sidebarWidth();
      expect(collapsed, lessThan(expanded));

      await app.resize(_kNarrowerDesktop);

      expect(app.sidebarWidth(), collapsed);
    },
  );

  testWidgets(
    'the sidebar width survives narrowing to the phone layout and widening '
    'back',
    (tester) async {
      final app = await _HomeApp.mount(tester);
      await app.dragSidebarEdge(60);
      final dragged = app.sidebarWidth();

      await app.resize(kMobileViewport);
      expect(find.byType(HomeSideMenu), findsNothing);

      await app.resize(kDesktopViewport);

      expect(app.sidebarWidth(), dragged);
    },
  );

  testWidgets(
    'a search made in the wide layout keeps its results when the window '
    'narrows to the phone layout',
    (tester) async {
      final app = await _HomeApp.mount(tester);

      await app.searchFromWideBar('cat');
      expect(app.isShowing(102), isFalse);
      final requests = app.harness.booruBackend.postQueries.length;

      await app.resize(kMobileViewport);

      expect(app.isShowing(101), isTrue);
      expect(app.isShowing(102), isFalse);
      expect(app.harness.booruBackend.postQueries.length, requests);
    },
  );
}

final class _HomeApp {
  _HomeApp._(this.tester, this.harness);

  static Future<_HomeApp> mount(WidgetTester tester) async {
    final harness = await HeadlessAppHarness.mount(
      tester,
      viewportSize: kDesktopViewport,
    );
    await harness.waitForListing(postId: 101);
    await harness.pumpUntilFound(find.byType(HomeSideMenu));
    return _HomeApp._(tester, harness);
  }

  final WidgetTester tester;
  final HeadlessAppHarness harness;

  double sidebarWidth() => tester.getSize(find.byType(HomeSideMenu)).width;

  bool isShowing(int postId) => postTile(postId).evaluate().isNotEmpty;

  Future<void> resize(Size size) async {
    harness.setViewport(size);
    await tester.pump();
    await harness.settle();
  }

  Future<void> dragSidebarEdge(double dx) async {
    final menu = tester.getRect(find.byType(HomeSideMenu));
    final gesture = await tester.startGesture(
      Offset(menu.right + 4, menu.center.dy),
    );
    for (var moved = 0.0; moved < dx; moved += 10) {
      await gesture.moveBy(const Offset(10, 0));
      await tester.pump();
    }
    await gesture.up();
    await harness.settle();
  }

  Future<void> toggleSidebar() async {
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await harness.settle();
  }

  Future<void> searchFromWideBar(String tag) async {
    final field = find.descendant(
      of: find.byType(DesktopSearchbar),
      matching: find.byType(EditableText),
    );
    await tester.tap(field);
    await tester.enterText(field, tag);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await harness.pumpUntil(
      () => harness.booruBackend.postQueries.contains(tag),
      description: 'search request for "$tag"',
    );
    await harness.waitForListing(postId: 101);
  }
}
