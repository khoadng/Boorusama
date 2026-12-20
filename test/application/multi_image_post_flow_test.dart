import 'dart:ui' show GestureSettings;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';

import 'package:boorusama/core/posts/details/src/widgets/post_details_item.dart';
import 'package:boorusama/core/posts/details/types.dart';
import 'package:boorusama/core/posts/post/types.dart';
import 'package:boorusama/core/settings/types.dart';
import 'package:boorusama/core/videos/player/widgets.dart';
import 'package:boorusama/foundation/platform.dart';

import 'support/app_flow_driver.dart';
import 'support/app_flow_finders.dart';
import 'support/fake_booru_backend.dart';
import 'support/fake_image_dio.dart';
import 'support/headless_app_harness.dart';
import 'support/keyboard_flow_driver.dart';
import 'support/paged_posts.dart';

void main() {
  testWidgets(
    'playing one video in a multi-page post leaves the next one unloaded',
    (tester) async {
      final flow = await _mount(
        tester,
        pageCount: 2,
        videoPages: {0, 1},
        autoPlayVideos: false,
      );
      await flow.driver.openPost(101);
      final play = find.byWidgetPredicate(
        (w) => w is KurumiCircularIconButton && w.semanticLabel == 'Play video',
      );
      await flow.harness.pumpUntilFound(play);
      await flow.tap(play);
      expect(find.byType(BooruVideo), findsOneWidget);
      await flow.swipe(const Offset(0, -300));
      expect(currentDetailPost(tester).pageIndex, 1);
      expect(find.byType(BooruVideo, skipOffstage: false), findsNothing);
      expect(play, findsOneWidget);
    },
  );

  testWidgets('the counter arrows move within the same post', (tester) async {
    final flow = await _mount(tester, pageCount: 3);
    await flow.driver.openPost(101);
    await flow.harness.settle();
    for (final (action, page) in [
      ('Next image', 2),
      ('Next image', 3),
      ('Previous image', 2),
      ('Previous image', 1),
    ]) {
      await tester.tap(find.byTooltip(action).hitTestable().first);
      await flow.harness.settle();
      expect(find.text('$page / 3'), findsOneWidget);
      expect(currentDetailPost(tester).pageIndex, page - 1);
    }
  });

  testWidgets(
    'a gradual upward drag advances the image before opening details',
    (tester) async {
      tester.view.gestureSettings = const GestureSettings(physicalTouchSlop: 8);
      addTearDown(tester.view.resetGestureSettings);
      final flow = await _mount(tester, pageCount: 3);
      await flow.driver.openPost(101);
      await flow.harness.settle();

      final start = tester.getCenter(postDetailsScaffold());
      final drag = await tester.startGesture(start);
      for (var step = 0; step < 45; step++) {
        await drag.moveBy(const Offset(0, -10));
        await tester.pump(const Duration(milliseconds: 10));
      }
      await drag.up();
      await flow.harness.settle();
      expect(flow.sheetOpen, isFalse);
      expect(currentDetailPost(tester).pageIndex, 1);
    },
  );

  testWidgets(
    'swiping up shows the next image of the post and swiping sideways still '
    'changes the post',
    (tester) async {
      final flow = await _mount(tester);

      await flow.driver.openPost(101);
      expect(find.text('1 / 30'), findsOneWidget);

      await flow.swipe(const Offset(0, -300));
      expect(currentDetailPost(tester).id, 101);
      expect(currentDetailPost(tester).pageIndex, 1);
      expect(find.text('2 / 30'), findsOneWidget);

      await flow.driver.swipeViewer(next: true);
      expect(currentDetailPost(tester).id, 102);
      expect(find.text('2 / 30'), findsNothing);
    },
  );

  testWidgets(
    'opening a post with several images fetches its next image before any '
    'swipe',
    (tester) async {
      final requests = <String>[];
      final flow = await _mount(tester, requests: requests);

      await flow.driver.openPost(101);
      await flow.harness.settle();

      expect(requests, contains(contains('/pages/101/1/')));
      expect(requests, isNot(contains(contains('/pages/101/2/'))));
    },
  );

  testWidgets(
    'a neighbouring post with several images only has its shown image fetched',
    (tester) async {
      final requests = <String>[];
      final flow = await _mount(tester, requests: requests);

      await flow.driver.openPost(102);
      await flow.harness.settle();

      expect(requests, contains(contains('/pages/101/0/')));
      expect(requests, isNot(contains(contains('/pages/101/1/'))));
    },
  );

  testWidgets('swiping up on the last image opens the info sheet', (
    tester,
  ) async {
    final flow = await _mount(tester, pageCount: 2);

    await flow.driver.openPost(101);
    await flow.swipe(const Offset(0, -300));
    expect(currentDetailPost(tester).pageIndex, 1);
    expect(flow.sheetOpen, isFalse);

    await flow.swipe(const Offset(0, -300));
    expect(currentDetailPost(tester).pageIndex, 1);
    expect(flow.sheetOpen, isTrue);
  });

  testWidgets(
    'in swipe-up mode swiping sideways changes the image and swiping up '
    'changes the post',
    (tester) async {
      final flow = await _mount(
        tester,
        swipeMode: PostDetailsSwipeMode.vertical,
      );

      await flow.driver.openPost(101);
      await flow.swipe(const Offset(-300, 0));
      expect(currentDetailPost(tester).id, 101);
      expect(currentDetailPost(tester).pageIndex, 1);

      await flow.swipe(const Offset(0, -300));
      expect(currentDetailPost(tester).id, 102);
    },
  );

  testWidgets(
    'the chosen image is still shown after swiping to another post and back',
    (tester) async {
      final flow = await _mount(tester);

      await flow.driver.openPost(101);
      await flow.swipe(const Offset(0, -300));
      await flow.swipe(const Offset(0, -300));
      expect(currentDetailPost(tester).pageIndex, 2);

      await flow.driver.swipeViewer(next: true);
      await flow.driver.swipeViewer(next: true);
      expect(currentDetailPost(tester).id, 103);

      await flow.driver.swipeViewer(next: false);
      await flow.driver.swipeViewer(next: false);
      expect(currentDetailPost(tester).id, 101);
      expect(currentDetailPost(tester).pageIndex, 2);
      expect(find.text('3 / 30'), findsOneWidget);
    },
  );

  testWidgets(
    'on a wide window the image buttons and shift+arrow keys step through '
    'the images while plain arrow keys still change the post',
    (tester) async {
      final flow = await _mount(
        tester,
        viewport: kDesktopViewport,
        platform: AppPlatform.macos,
      );

      await flow.driver.openPost(101);
      expect(_button('Previous image'), findsNothing);

      await flow.tap(_button('Next image'));
      expect(currentDetailPost(tester).pageIndex, 1);
      expect(find.text('2 / 30'), findsOneWidget);

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      await flow.harness.settle();
      expect(currentDetailPost(tester).id, 101);
      expect(currentDetailPost(tester).pageIndex, 2);

      await flow.tap(_button('Previous image'));
      expect(currentDetailPost(tester).pageIndex, 1);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await flow.harness.settle();
      expect(currentDetailPost(tester).id, 102);
    },
  );
}

Finder _button(String tooltip) => find.byWidgetPredicate(
  (widget) => widget is KurumiTooltip && widget.message == tooltip,
  description: 'button $tooltip',
);

Future<_Flow> _mount(
  WidgetTester tester, {
  int pageCount = 30,
  Set<int> videoPages = const {},
  bool autoPlayVideos = true,
  Size viewport = kMobileViewport,
  AppPlatform platform = AppPlatform.unknown,
  PostDetailsSwipeMode? swipeMode,
  List<String>? requests,
}) async {
  final backend = FakeBooruBackend()
    ..enqueuePosts(
      page: 1,
      posts: <Post>[
        testPagedPost(101, pageCount: pageCount, videoPages: videoPages),
        ...testPostRange(102, 104),
      ],
    )
    ..enqueuePosts(page: 2, posts: const []);
  const settings = Settings.defaultSettings;
  final harness = await HeadlessAppHarness.mount(
    tester,
    booruBackend: backend,
    runtime: backend.createRuntime(
      platform: platform,
      settings: settings.copyWith(
        viewer: settings.viewer.copyWith(
          swipeMode: swipeMode,
          autoPlayVideos: autoPlayVideos,
        ),
      ),
    ),
    viewportSize: viewport,
    loadImages: requests != null,
    additionalOverrides: [
      if (requests != null) deterministicImageDioOverride(requests: requests),
    ],
  );
  await harness.pumpUntilFound(postTile(101));
  return _Flow(tester, harness);
}

final class _Flow {
  _Flow(this.tester, this.harness);

  final WidgetTester tester;
  final HeadlessAppHarness harness;

  AppFlowDriver get driver => harness.driver;

  bool get sheetOpen => PostDetailsPageViewScope.of(
    tester.element(find.byWidgetPredicate((w) => w is PostDetailsItem).first),
  ).isExpanded;

  Future<void> swipe(Offset offset) async {
    await tester.flingFrom(
      tester.getCenter(postDetailsScaffold()),
      offset,
      1500,
    );
    await tester.pump();
    await harness.settle();
  }

  Future<void> tap(Finder finder) async {
    await tester.tap(finder);
    await tester.pump();
    await harness.settle();
  }
}
