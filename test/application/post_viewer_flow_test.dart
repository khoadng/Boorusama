import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart' as km;
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart'
    show CircularProgressIndicator, Icons, ListTile;

import 'package:boorusama/core/blacklists/providers.dart';
import 'package:boorusama/core/errors/error.dart';
import 'package:boorusama/core/home/src/pages/entry_page.dart';
import 'package:boorusama/core/search/search/widgets.dart';
import 'package:boorusama/core/posts/details/src/widgets/page_turn_indicator.dart';
import 'package:boorusama/core/posts/details/src/widgets/post_feed_load_status.dart';
import 'package:boorusama/core/posts/details/types.dart';
import 'package:boorusama/core/posts/details/widgets.dart';
import 'package:boorusama/core/posts/details_pageview/src/page_nav_button.dart';
import 'package:boorusama/core/posts/details_pageview/widgets.dart';
import 'package:boorusama/core/posts/details_parts/widgets.dart';
import 'package:boorusama/core/posts/explores/widgets.dart';
import 'package:boorusama/core/posts/listing/types.dart';
import 'package:boorusama/core/posts/post/types.dart';
import 'package:boorusama/core/posts/post/widgets.dart';
import 'package:boorusama/core/posts/slideshow/types.dart';
import 'package:boorusama/core/settings/types.dart';
import 'package:boorusama/core/videos/player/widgets.dart';
import 'package:boorusama/foundation/platform.dart';

import 'support/app_flow_driver.dart';
import 'support/app_flow_finders.dart';
import 'support/fake_booru_backend.dart';
import 'support/headless_app_harness.dart';
import 'support/keyboard_flow_driver.dart';

void main() {
  testWidgets(
    'manual video playback lets slides advance without loading the clip',
    (tester) async {
      const defaults = Settings.defaultSettings;
      final flow = await _mount(
        tester,
        settings: defaults.copyWith(
          viewer: defaults.viewer.copyWith(
            autoPlayVideos: false,
            slideshowInterval: 1,
          ),
        ),
        posts: [
          TestPost(id: 101),
          TestPost(id: 102, format: '.mp4'),
          TestPost(id: 103),
        ],
      );
      await flow.driver.openPost(101);
      await flow.startSlideshow();
      expect(await flow.nextSlides(1), [102]);
      expect(find.byType(BooruVideo, skipOffstage: false), findsNothing);
      expect(await flow.nextSlides(1), [103]);
      await flow.driver.goBack();
    },
  );

  testWidgets('manual video playback waits for Play on every visit', (
    tester,
  ) async {
    const defaults = Settings.defaultSettings;
    final flow = await _mount(
      tester,
      settings: defaults.copyWith(
        viewer: defaults.viewer.copyWith(autoPlayVideos: false),
      ),
      posts: [
        TestPost(id: 101, format: '.mp4'),
        TestPost(id: 102, format: '.webm'),
        TestPost(id: 103),
      ],
    );
    await flow.driver.openPost(101);
    final play = find.byWidgetPredicate(
      (w) => w is KurumiCircularIconButton && w.semanticLabel == 'Play video',
    );
    final player = find.byType(BooruVideo, skipOffstage: false);
    await flow.harness.pumpUntilFound(play);
    await tester.pump(const Duration(seconds: 5));
    expect(player, findsNothing);
    await tester.tap(play);
    await flow.harness.pumpUntilFound(player);
    expect(tester.widget<BooruVideo>(player).shouldInitialize, isTrue);
    await flow.swipe(_Swipe.next);
    expect(currentDetailPost(tester).id, 102);
    expect(player, findsNothing);
    expect(play, findsOneWidget);
    await flow.swipe(_Swipe.previous);
    expect(player, findsNothing);
    expect(play, findsOneWidget);
  });

  testWidgets(
    'videos initialize automatically with the default viewer settings',
    (tester) async {
      final flow = await _mount(
        tester,
        posts: [TestPost(id: 101, format: '.mp4')],
      );
      await flow.driver.openPost(101);
      await flow.harness.settle();
      expect(
        tester.widget<BooruVideo>(find.byType(BooruVideo)).shouldInitialize,
        isTrue,
      );
    },
  );

  testWidgets(
    'swiping in the viewer moves through the grid posts and stops at both ends',
    (tester) async {
      final flow = await _mount(tester, posts: testPostRange(101, 103));

      await flow.driver.openPost(101);
      await flow.swipe(_Swipe.previous);
      expect(currentDetailPost(tester).id, 101);

      await flow.swipe(_Swipe.next);
      await flow.swipe(_Swipe.next);
      expect(currentDetailPost(tester).id, 103);

      await flow.swipe(_Swipe.next);
      expect(currentDetailPost(tester).id, 103);

      await flow.swipe(_Swipe.previous);
      expect(currentDetailPost(tester).id, 102);
    },
  );

  final returnCases = [
    (name: 'a post further down', open: 101, swipes: 14, expected: 115),
    (name: 'a post further up', open: 120, swipes: -15, expected: 105),
  ];

  for (final c in returnCases) {
    testWidgets(
      'going back after swiping to ${c.name} shows that post in the grid',
      (tester) async {
        final flow = await _mount(tester, posts: testPostRange(101, 124));

        await flow.driver.openPost(c.open);
        for (var i = 0; i < c.swipes.abs(); i++) {
          await flow.swipe(c.swipes > 0 ? _Swipe.next : _Swipe.previous);
        }
        expect(currentDetailPost(tester).id, c.expected);

        await flow.driver.goBack();
        await flow.harness.settle();

        expect(flow.isOnScreen(postTile(c.expected)), isTrue);
      },
    );
  }

  testWidgets(
    'the viewer opened from the grid shows the posts loaded so far',
    (tester) async {
      final backend =
          FakeBooruBackend(
              strictPostScripts: true,
              showTagsAndRelatedPosts: true,
            )
            ..enqueuePosts(page: 1, posts: testPostRange(101, 124))
            ..enqueuePosts(page: 2, posts: testPostRange(125, 148))
            ..enqueuePosts(page: 3, posts: const []);
      final flow = await _mount(tester, backend: backend);

      await flow.driver.scrollToLoadPage(2);
      await flow.harness.pumpUntil(
        () => loadedPostIds(tester).length == 48,
        description: 'page two to append',
      );

      await flow.driver.openPost(147);
      await flow.swipe(_Swipe.next);
      expect(currentDetailPost(tester).id, 148);

      await flow.swipe(_Swipe.previous);
      await flow.swipe(_Swipe.previous);
      expect(currentDetailPost(tester).id, 146);
    },
  );

  testWidgets(
    'in paginated mode swiping stays within the page the viewer was opened '
    'from until a pull goes far enough past either end',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103)), (2, testPostRange(104, 106))],
      );
      await flow.openGridPage(2);

      await flow.driver.openPost(105);
      await flow.swipe(_Swipe.next);
      await flow.pull(_Swipe.next, distance: 60);
      expect(currentDetailPost(tester).id, 106);

      await flow.swipe(_Swipe.previous);
      await flow.swipe(_Swipe.previous);
      await flow.pull(_Swipe.previous, distance: 60);
      expect(currentDetailPost(tester).id, 104);
      expect(flow.listingPages, [1, 2]);

      await flow.driver.goBack();
      await flow.harness.settle();
      expect(postController(tester).page, 2);
      expect(flow.isOnScreen(postTile(104)), isTrue);
    },
  );

  testWidgets(
    'switching between the large and small layouts with the viewer open '
    'keeps the grid, so the viewer can still turn pages and back lands on '
    'the page it reached',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        viewport: kDesktopViewport,
        pages: [(1, testPostRange(101, 103)), (2, testPostRange(104, 106))],
      );

      await flow.driver.openPost(102);
      flow.harness.setViewport(kMobileViewport);
      await tester.pump();
      await flow.harness.settle();
      expect(currentDetailPost(tester).id, 102);

      await flow.swipe(_Swipe.next);
      await flow.pull(_Swipe.next);
      await flow.harness.pumpUntil(
        () => currentDetailPost(tester).id == 104,
        description: 'the viewer to land on the first post of page two',
      );

      flow.harness.setViewport(kDesktopViewport);
      await tester.pump();
      await flow.harness.settle();
      await flow.press(LogicalKeyboardKey.arrowRight);
      expect(currentDetailPost(tester).id, 105);

      await flow.driver.goBack();
      await flow.harness.settle();
      expect(flow.listingPages, [1, 2]);
      expect(postController(tester).page, 2);
      expect(flow.isOnScreen(postTile(105)), isTrue);
    },
  );

  testWidgets(
    'a post opened from an explore row only swipes through that row and '
    'never offers another page',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103))],
      );
      Navigator.of(tester.element(find.byType(EntryPage))).push(
        km.MaterialPageRoute<void>(
          builder: (_) => km.Scaffold(
            body: ExploreList(posts: testPostRange(201, 203)),
          ),
        ),
      );
      await flow.harness.pumpUntilFound(find.byType(ExploreList));
      await flow.harness.settle();

      final cards = find.descendant(
        of: find.byType(ExploreList),
        matching: find.byType(ExplicitContentBlockOverlay),
      );
      await tester.tap(cards.at(1));
      await tester.pump();
      await flow.harness.pumpUntil(
        () =>
            postDetailsScaffold().evaluate().isNotEmpty &&
            currentDetailPost(tester).id == 202,
        description: 'details for the second explore post',
      );

      await flow.swipe(_Swipe.next);
      await flow.swipe(_Swipe.next);
      expect(currentDetailPost(tester).id, 203);

      await flow.pull(_Swipe.next);
      await flow.press(LogicalKeyboardKey.arrowRight);
      expect(_viewerPageChip, findsNothing);

      await flow.swipe(_Swipe.previous);
      await flow.swipe(_Swipe.previous);
      await flow.swipe(_Swipe.previous);
      expect(currentDetailPost(tester).id, 201);

      await flow.driver.goBack();
      expect(find.byType(ExploreList), findsOneWidget);
      expect(flow.listingPages, [1]);
    },
  );

  testWidgets(
    'the details sheet shows the tags of the post on screen after swiping',
    (tester) async {
      final flow = await _mount(tester, posts: _tagged(101, 106));

      await flow.driver.openPost(102);
      await flow.swipe(_Swipe.next);
      await flow.swipe(_Swipe.next);
      await flow.openTags();

      expect(_tagChip('post_104'), findsOneWidget);
      expect(_tagChip('post_102'), findsNothing);
      expect(_tagChip('post_103'), findsNothing);
    },
  );

  testWidgets(
    'a related post opened inside the viewer opens its own viewer, and going '
    'back returns to the first viewer and then the grid at the right posts',
    (tester) async {
      final flow = await _mount(tester, posts: _tagged(101, 124));

      await flow.driver.openPost(113);
      await flow.swipe(_Swipe.next);
      await flow.swipe(_Swipe.next);
      expect(currentDetailPost(tester).id, 115);

      await flow.openInfo();
      await flow.openRelatedPost(1);
      expect(currentDetailPost(tester).id, fakeRelatedPosts[1].id);

      await flow.swipe(_Swipe.next);
      await flow.swipe(_Swipe.next);
      expect(currentDetailPost(tester).id, fakeRelatedPosts.last.id);

      await tester.binding.handlePopRoute();
      await flow.harness.pumpUntil(
        () =>
            find.byType(PostDetailsPageScaffold).evaluate().length == 1 &&
            currentDetailPost(tester).id == 115,
        description: 'the first viewer to come back on post 115',
      );

      await flow.closeInfo();
      await flow.driver.goBack();
      await flow.harness.settle();
      expect(flow.isOnScreen(postTile(115)), isTrue);
    },
  );

  testWidgets(
    'searching a tag from the viewer opens a second grid, and going back '
    'through both viewers lands each grid on its own post',
    (tester) async {
      final backend =
          FakeBooruBackend(
              strictPostScripts: true,
              showTagsAndRelatedPosts: true,
            )
            ..enqueuePosts(page: 1, posts: _tagged(101, 124))
            ..enqueuePosts(page: 2, posts: const [])
            ..enqueuePosts(query: 'shared', page: 1, posts: _tagged(201, 224))
            ..enqueuePosts(query: 'shared', page: 2, posts: const []);
      final flow = await _mount(tester, backend: backend);

      await flow.driver.openPost(112);
      await flow.swipe(_Swipe.next);
      await flow.openTags();
      await tester.tap(_tagChip('shared'));
      await tester.pump();
      await flow.harness.pumpUntilFound(find.byType(SearchPageScaffold));
      await flow.harness.pumpUntilFound(postTile(201));

      await flow.driver.openPost(214);
      for (var i = 0; i < 4; i++) {
        await flow.swipe(_Swipe.next);
      }
      expect(currentDetailPost(tester).id, 218);

      await flow.driver.goBack();
      await flow.harness.settle();
      expect(find.byType(SearchPageScaffold), findsOneWidget);
      expect(flow.isOnScreen(postTile(218)), isTrue);

      await tester.binding.handlePopRoute();
      await flow.harness.pumpUntil(
        () => find.byType(SearchPageScaffold).evaluate().isEmpty,
        description: 'search page to close',
      );
      expect(currentDetailPost(tester).id, 113);

      await flow.closeInfo();
      await flow.driver.goBack();
      await flow.harness.settle();
      expect(flow.isOnScreen(postTile(113)), isTrue);
    },
  );

  testWidgets(
    'blacklisting every loaded post explains the empty grid and can be undone',
    (tester) async {
      final flow = await _mount(
        tester,
        posts: _tagged(101, 106),
        viewport: const Size(430, 932),
      );
      final grid = postController(tester);

      await flow.harness
          .read(globalBlacklistedTagsProvider.notifier)
          .addTagWithToast(
            tester.element(postTile(103)),
            'shared',
          );
      for (var i = 0; i < 100 && grid.items.any((p) => p.id == 103); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(grid.items.map((p) => p.id), isNot(contains(103)));

      await tester.pump(const Duration(milliseconds: 400));
      final strings = appStrings(tester);
      final message = find.text(
        strings.blacklisted_tags.hidden_by(count: 6, tag: 'shared'),
      );
      await flow.harness.pumpUntilFound(message);
      await tester.tap(find.text(strings.favorite_tags.undo));
      for (var i = 0; i < 100 && grid.items.isEmpty; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(grid.items, hasLength(6));
      await flow.harness.pumpUntil(
        () => message.evaluate().isEmpty,
        description: 'blacklist notice to disappear after Undo',
      );
    },
  );

  testWidgets(
    'blacklisting a tag of the post on screen keeps the viewer on that post, '
    'and the grid hides it once you go back',
    (tester) async {
      final flow = await _mount(
        tester,
        posts: _tagged(101, 106),
        viewport: const Size(430, 932),
      );
      final grid = postController(tester);

      await flow.driver.openPost(103);
      await flow.openTags();
      await tester.longPress(_tagChip('post_103'));
      await tester.pump();
      await flow.harness.settle();
      await flow.driver.tapText(
        appStrings(tester).tags.actions.add_to_blacklist_global,
        ensureVisible: true,
      );
      for (var i = 0; i < 100 && grid.items.any((p) => p.id == 103); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      expect(grid.items.map((p) => p.id), isNot(contains(103)));

      await flow.closeInfo();
      expect(currentDetailPost(tester).id, 103);

      await flow.swipe(_Swipe.next);
      expect(currentDetailPost(tester).id, 104);
      await flow.swipe(_Swipe.previous);
      expect(currentDetailPost(tester).id, 103);

      await flow.driver.goBack();
      await flow.harness.settle();
      expect(postTile(103), findsNothing);
      expect(flow.isOnScreen(postTile(104)), isTrue);
    },
  );

  testWidgets(
    'the slideshow moves through the posts in order and starts over after '
    'the last one',
    (tester) async {
      const settings = Settings.defaultSettings;
      final flow = await _mount(
        tester,
        posts: testPostRange(101, 103),
        settings: settings.copyWith(
          viewer: settings.viewer.copyWith(slideshowInterval: 1),
        ),
      );

      await flow.driver.openPost(102);
      await flow.startSlideshow();

      expect(await flow.nextSlides(3), [103, 101, 102]);

      await flow.driver.goBack();
      await tester.pump(const Duration(seconds: 3));
      await flow.harness.settle();
    },
  );

  testWidgets(
    'a random slideshow fetches the next page before it runs out of unseen '
    'posts and works the new posts in without repeating any',
    (tester) async {
      final backend =
          FakeBooruBackend(
              strictPostScripts: true,
              showTagsAndRelatedPosts: true,
            )
            ..enqueuePosts(page: 1, posts: testPostRange(101, 120))
            ..enqueuePosts(page: 2, posts: testPostRange(121, 123))
            ..enqueuePosts(page: 3, posts: const []);
      const settings = Settings.defaultSettings;
      final flow = await _mount(
        tester,
        backend: backend,
        settings: settings.copyWith(
          viewer: settings.viewer.copyWith(
            slideshowInterval: 1,
            slideshowDirection: SlideshowDirection.random,
          ),
        ),
      );

      await flow.driver.openPost(101);
      expect(flow.listingPages, [1]);
      await flow.startSlideshow();

      final seen = <int>[];
      int? fetchedAfter;
      var last = 101;
      for (var i = 0; i < 600 && seen.length < 22; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        final id = currentDetailPost(tester).id;
        if (id == last) continue;
        seen.add(id);
        last = id;
        if (fetchedAfter == null && flow.listingPages.contains(2)) {
          fetchedAfter = seen.length;
        }
      }

      expect(fetchedAfter, isNotNull);
      expect(fetchedAfter, lessThan(19));
      expect(seen.toSet(), hasLength(seen.length));
      expect(seen, containsAll([121, 122, 123]));
      expect(seen, isNot(contains(101)));

      await flow.driver.goBack();
      await tester.pump(const Duration(seconds: 3));
      await flow.harness.settle();
    },
  );

  testWidgets(
    'a paginated slideshow waits on the last post and continues from the '
    'first post of the next page with the toolbar hidden',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103))],
      );
      final gate = flow.gatePage(2);
      final grid = postController(tester);

      await flow.driver.openPost(102);
      final viewer = _viewerController(tester);
      await flow.startSlideshow();
      await flow.waitForSlideshowToLeave(102);
      expect(currentDetailPost(tester).id, 103);
      await flow.harness.pumpUntilFound(
        find.text(appStrings(tester).infinite_scroll.loading_page(page: 2)),
      );
      await tester.pump(const Duration(seconds: 3));
      expect(currentDetailPost(tester).id, 103);
      expect(flow.listingPages, [1, 2]);
      expect(viewer.overlay.value, isFalse);

      gate.completeSuccess(testPostResult(testPostRange(104, 105), maxPage: 3));
      await flow.waitForSlideshowToLeave(103);
      expect(currentDetailPost(tester).id, 104);
      expect(viewer.overlay.value, isFalse);
      await flow.waitForSlideshowToLeave(104);
      expect(currentDetailPost(tester).id, 105);
      expect(grid.page, 2);
      expect(grid.focusedPostId.value, 105);

      await flow.driver.goBack();
      await flow.harness.settle();
      expect(flow.isOnScreen(postTile(105)), isTrue);
    },
  );

  testWidgets(
    'stopping a slideshow during a page turn keeps it stopped when the '
    'new page arrives',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103))],
      );
      final gate = flow.gatePage(2);
      await flow.driver.openPost(103);
      await flow.startSlideshow();
      await flow.harness.pumpUntilFound(
        find.text(appStrings(tester).infinite_scroll.loading_page(page: 2)),
      );

      const position = Offset(100, 200);
      await tester.tapAt(position);
      await tester.pump(const Duration(milliseconds: 100));
      await tester.tapAt(position);
      await tester.pump();
      expect(_viewerController(tester).slideshowController.isRunning, isFalse);

      gate.completeSuccess(testPostResult(testPostRange(104, 106), maxPage: 3));
      await flow.waitForSlideshowToLeave(103);
      await tester.pump(const Duration(seconds: 2));
      await flow.harness.settle();
      expect(currentDetailPost(tester).id, 104);
      expect(flow.listingPages, [1, 2]);
    },
  );

  for (final c in [
    (interval: 1.0, transition: 'with transitions'),
    (interval: 0.1, transition: 'without transitions'),
  ]) {
    testWidgets(
      'a backward slideshow continues from the last post of the previous page '
      '${c.transition}',
      (tester) async {
        final flow = await _mountPaginated(
          tester,
          pages: [
            (1, testPostRange(101, 103)),
            (2, testPostRange(104, 105)),
            (1, testPostRange(101, 103)),
            (2, testPostRange(104, 105)),
          ],
          slideshowDirection: SlideshowDirection.backward,
          slideshowInterval: c.interval,
        );
        await flow.openGridPage(2);
        await flow.driver.openPost(105);
        await flow.startSlideshow();

        expect(await flow.nextSlides(5), [104, 103, 102, 101, 105]);
        expect(flow.listingPages, [1, 2, 1, 2]);
      },
    );
  }

  testWidgets(
    'a random slideshow shows every post once on each results page '
    'before turning to the next',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [
          (1, testPostRange(101, 103)),
          (2, testPostRange(104, 106)),
          (3, testPostRange(107, 107)),
        ],
        slideshowDirection: SlideshowDirection.random,
      );
      await flow.driver.openPost(102);
      await flow.startSlideshow();

      expect(await flow.nextSlides(2), unorderedEquals([101, 103]));
      expect(flow.listingPages, [1]);
      expect(await flow.nextSlides(3), unorderedEquals([104, 105, 106]));
      expect(await flow.nextSlides(1), [107]);
      expect(flow.listingPages, [1, 2, 3]);
    },
  );

  testWidgets(
    'a paginated slideshow loops back to its starting page and remembers '
    'where the results ended',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [
          (1, testPostRange(101, 102)),
          (2, testPostRange(103, 103)),
          (3, const []),
          (1, testPostRange(101, 102)),
          (2, testPostRange(103, 103)),
          (1, testPostRange(101, 102)),
        ],
      );
      await flow.driver.openPost(102);
      await flow.startSlideshow();

      expect(await flow.nextSlides(5), [103, 101, 102, 103, 101]);
      expect(flow.listingPages, [1, 2, 3, 1, 2, 1]);
    },
  );

  testWidgets(
    'the slideshow progress bar restarts when consecutive pages have '
    'one post each',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 101)), (2, testPostRange(102, 102))],
      );
      await flow.driver.openPost(101);
      await flow.startSlideshow();
      await flow.waitForSlideshowToLeave(101);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 250));

      final progress = tester.widget<km.LinearProgressIndicator>(
        find.byType(km.LinearProgressIndicator),
      );
      expect(currentDetailPost(tester).id, 102);
      expect(progress.value, inExclusiveRange(0, 0.5));
    },
  );

  testWidgets(
    'a paginated slideshow loops at the site page limit without '
    'requesting an inaccessible page',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [
          (1, testPostRange(101, 103)),
          (2, testPostRange(104, 106)),
          (3, testPostRange(107, 107)),
          (2, testPostRange(104, 106)),
        ],
      );
      await flow.openGridPage(2);
      await flow.driver.openPost(106);
      await flow.startSlideshow();

      expect(await flow.nextSlides(3), [107, 104, 105]);
      expect(flow.listingPages, [1, 2, 3, 2]);
    },
  );

  testWidgets(
    'a paginated slideshow holds the current slide on failure and '
    'continues after retrying',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103))],
      );
      flow.failPageTwoOnce();
      final retry = appStrings(tester).generic.action.retry;

      await flow.driver.openPost(103);
      await flow.startSlideshow();
      await flow.harness.pumpUntilFound(find.text(retry));
      await tester.pump(const Duration(seconds: 3));
      expect(currentDetailPost(tester).id, 103);
      expect(flow.listingPages, [1, 2]);

      await tester.tap(find.text(retry));
      expect(await flow.nextSlides(2), [104, 105]);
      expect(flow.listingPages, [1, 2, 2]);
    },
  );

  testWidgets(
    'in infinite mode the slideshow waits for the next page at the last '
    'post and keeps going into it instead of starting over',
    (tester) async {
      final backend = FakeBooruBackend(
        strictPostScripts: true,
        showTagsAndRelatedPosts: true,
      )..enqueuePosts(page: 1, posts: testPostRange(101, 103));
      final gate = backend.enqueuePostGate(
        siteUrl: backend.config.url,
        query: '',
        page: 2,
      );
      backend.enqueuePosts(page: 3, posts: const []);
      const settings = Settings.defaultSettings;
      final flow = await _mount(
        tester,
        backend: backend,
        settings: settings.copyWith(
          viewer: settings.viewer.copyWith(slideshowInterval: 1),
        ),
      );

      await flow.driver.openPost(102);
      await flow.startSlideshow();
      await flow.waitForSlideshowToLeave(102);
      expect(currentDetailPost(tester).id, 103);

      for (var i = 0; i < 6; i++) {
        await tester.pump(const Duration(milliseconds: 500));
        expect(currentDetailPost(tester).id, 103);
      }

      gate.completeSuccess(testPostResult(testPostRange(104, 106)));
      await flow.waitForSlideshowToLeave(103);
      expect(currentDetailPost(tester).id, 104);

      await flow.driver.goBack();
      await tester.pump(const Duration(seconds: 2));
    },
  );

  testWidgets(
    'swiping toward the end of the loaded posts loads the next page, and '
    'going back shows the post from that page in the grid',
    (tester) async {
      final backend =
          FakeBooruBackend(
              strictPostScripts: true,
              showTagsAndRelatedPosts: true,
            )
            ..enqueuePosts(page: 1, posts: testPostRange(101, 124))
            ..enqueuePosts(page: 2, posts: testPostRange(125, 148))
            ..enqueuePosts(page: 3, posts: const []);
      final flow = await _mount(tester, backend: backend);
      final grid = postController(tester);

      await flow.driver.openPost(116);
      expect(flow.listingPages, [1]);

      for (var i = 0; i < 14; i++) {
        await flow.swipe(_Swipe.next);
      }
      expect(currentDetailPost(tester).id, 130);
      expect(flow.listingPages, [1, 2]);
      expect(grid.allItems, hasLength(48));

      await flow.driver.goBack();
      await flow.harness.settle();
      expect(flow.isOnScreen(postTile(130)), isTrue);
    },
  );

  testWidgets(
    'while the next page is loading the last post shows that more are '
    'coming, and they can be swiped to once they arrive',
    (tester) async {
      final backend = FakeBooruBackend(
        strictPostScripts: true,
        showTagsAndRelatedPosts: true,
      )..enqueuePosts(page: 1, posts: testPostRange(101, 104));
      final gate = backend.enqueuePostGate(
        siteUrl: backend.config.url,
        query: '',
        page: 2,
      );
      backend.enqueuePosts(page: 3, posts: const []);
      final flow = await _mount(tester, backend: backend);

      await flow.driver.openPost(103);
      await flow.swipe(_Swipe.next);
      expect(currentDetailPost(tester).id, 104);
      expect(flow.loadingMore, findsOneWidget);

      gate.completeSuccess(testPostResult(testPostRange(105, 108)));
      await flow.harness.pumpUntil(
        () => flow.loadingMore.evaluate().isEmpty,
        description: 'page two to arrive',
      );

      await flow.swipe(_Swipe.next);
      expect(currentDetailPost(tester).id, 105);
    },
  );

  testWidgets(
    'when the next page fails the last post offers a retry that loads it',
    (tester) async {
      final backend =
          FakeBooruBackend(
              strictPostScripts: true,
              showTagsAndRelatedPosts: true,
            )
            ..enqueuePosts(page: 1, posts: testPostRange(101, 104))
            ..enqueuePostFailure(
              siteUrl: FakeBooruBackend.siteUrl,
              query: '',
              page: 2,
              error: AppError(
                type: AppErrorType.cannotReachServer,
                message: 'page two unavailable',
              ),
            )
            ..enqueuePosts(page: 2, posts: testPostRange(105, 108))
            ..enqueuePosts(page: 3, posts: const []);
      final flow = await _mount(tester, backend: backend);

      await flow.driver.openPost(104);
      final t = appStrings(tester);
      await flow.harness.pumpUntilFound(find.text(t.generic.action.retry));

      await flow.driver.tapText(t.generic.action.retry, ensureVisible: true);
      await flow.harness.pumpUntil(
        () =>
            find.text(t.generic.action.retry).evaluate().isEmpty &&
            flow.loadingMore.evaluate().isEmpty,
        description: 'page two to load after retrying',
      );
      expect(flow.listingPages, [1, 2, 2]);

      await flow.swipe(_Swipe.next);
      expect(currentDetailPost(tester).id, 105);
    },
  );

  testWidgets(
    'pressing the arrow on the last post while the next page loads moves on '
    'by exactly one post once it arrives',
    (tester) async {
      final backend = FakeBooruBackend(
        strictPostScripts: true,
        showTagsAndRelatedPosts: true,
      )..enqueuePosts(page: 1, posts: testPostRange(101, 103));
      final gate = backend.enqueuePostGate(
        siteUrl: backend.config.url,
        query: '',
        page: 2,
      );
      backend.enqueuePosts(page: 3, posts: const []);
      final flow = await _mount(tester, backend: backend);
      final t = appStrings(tester);

      await flow.driver.openPost(103);
      await flow.press(LogicalKeyboardKey.arrowRight);
      await flow.press(LogicalKeyboardKey.arrowRight);
      await flow.press(LogicalKeyboardKey.arrowRight);
      expect(currentDetailPost(tester).id, 103);
      expect(find.text(t.infinite_scroll.loading_more), findsOneWidget);

      gate.completeSuccess(testPostResult(testPostRange(104, 106)));
      await flow.harness.pumpUntil(
        () => currentDetailPost(tester).id != 103,
        description: 'the viewer to move on once page two arrives',
      );
      await flow.harness.settle();
      expect(currentDetailPost(tester).id, 104);
    },
  );

  testWidgets(
    'in paginated mode holding the arrow key runs to the last post and '
    'highlights the next page without turning it, a fresh press turns it',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103)), (2, testPostRange(104, 106))],
      );

      await flow.driver.openPost(102);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
      await flow.harness.settle();
      for (var i = 0; i < 4; i++) {
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
        await flow.harness.settle();
      }
      expect(currentDetailPost(tester).id, 103);
      expect(_viewerPageChip, findsOneWidget);
      expect(flow.listingPages, [1]);

      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
      await flow.press(LogicalKeyboardKey.arrowRight);
      await flow.harness.pumpUntil(
        () => currentDetailPost(tester).id == 104,
        description: 'a fresh press to turn to page two',
      );
    },
  );

  testWidgets(
    'on a small screen holding the arrow key keeps turning whole posts '
    'instead of crawling',
    (tester) async {
      final flow = await _mount(tester, posts: testPostRange(101, 110));

      await flow.driver.openPost(101);
      await tester.sendKeyDownEvent(LogicalKeyboardKey.arrowRight);
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 33));
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.arrowRight);
      }
      await tester.sendKeyUpEvent(LogicalKeyboardKey.arrowRight);
      await flow.harness.settle();

      expect(currentDetailPost(tester).id, greaterThanOrEqualTo(103));
    },
  );

  testWidgets(
    'the last post says so once the site has no more posts',
    (tester) async {
      final flow = await _mount(tester, posts: testPostRange(101, 103));

      await flow.driver.openPost(102);
      final t = appStrings(tester);
      expect(find.text(t.infinite_scroll.nore_more_data), findsNothing);

      await flow.swipe(_Swipe.next);
      await flow.harness.pumpUntilFound(
        find.text(t.infinite_scroll.nore_more_data),
      );
      expect(flow.listingPages, [1, 2]);

      await flow.press(LogicalKeyboardKey.arrowRight);
      expect(currentDetailPost(tester).id, 103);
      expect(find.text(t.infinite_scroll.nore_more_data), findsOneWidget);
    },
  );

  testWidgets(
    'in paginated mode pulling past the last post turns to the next page, '
    'and the viewer and the grid both move to it',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103)), (2, testPostRange(104, 106))],
      );
      final grid = postController(tester);

      await flow.driver.openPost(102);
      await flow.swipe(_Swipe.next);
      expect(_viewerPageChip, findsNothing);

      await flow.pull(_Swipe.next, distance: 40);
      expect(currentDetailPost(tester).id, 103);
      expect(flow.listingPages, [1]);

      await flow.pull(_Swipe.next);
      await flow.harness.pumpUntil(
        () => currentDetailPost(tester).id == 104,
        description: 'the viewer to land on the first post of page two',
      );
      expect(grid.page, 2);

      await flow.swipe(_Swipe.next);
      expect(currentDetailPost(tester).id, 105);

      await flow.driver.goBack();
      await flow.harness.settle();
      expect(postController(tester).page, 2);
      expect(flow.isOnScreen(postTile(105)), isTrue);
    },
  );

  testWidgets(
    'in paginated mode easing back a little during a pull past the last '
    'post keeps the pull, the page badge holds its size across the '
    'threshold, and the page still turns',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103)), (2, testPostRange(104, 106))],
      );

      await flow.driver.openPost(103);
      final pages = find
          .descendant(
            of: postDetailsScaffold(),
            matching: find.byType(PageView),
          )
          .first;
      final gesture = await tester.startGesture(tester.getCenter(pages));
      Size? sizeBeforeThreshold;
      for (var i = 0; i < 10; i++) {
        await gesture.moveBy(const Offset(-25, 0));
        await tester.pump(const Duration(milliseconds: 16));
        if (i == 2) sizeBeforeThreshold = tester.getSize(_viewerPageChip);
      }
      expect(tester.getSize(_viewerPageChip), sizeBeforeThreshold);
      for (var i = 0; i < 4; i++) {
        await gesture.moveBy(const Offset(10, 0));
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(_viewerPageChip, findsOneWidget);
      expect(textMissingMaterial(), findsNothing);
      expect(currentDetailPost(tester).id, 103);

      await gesture.up();
      await tester.pump();
      await flow.harness.pumpUntil(
        () => currentDetailPost(tester).id == 104,
        description: 'the viewer to land on the first post of page two',
      );
    },
  );

  testWidgets(
    'in paginated mode pulling past the first post turns to the previous '
    'page and lands on its last post',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [
          (1, testPostRange(101, 103)),
          (2, testPostRange(104, 106)),
          (1, testPostRange(101, 103)),
        ],
      );
      await flow.openGridPage(2);
      final grid = postController(tester);

      await flow.driver.openPost(104);
      await flow.pull(_Swipe.previous);
      await flow.harness.pumpUntil(
        () => currentDetailPost(tester).id == 103,
        description: 'the viewer to land on the last post of page one',
      );
      expect(grid.page, 1);
    },
  );

  testWidgets(
    'in paginated mode the arrow key needs a second press on the last post '
    'to turn the page, and the opposite arrow backs out',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103)), (2, testPostRange(104, 106))],
      );

      await flow.driver.openPost(103);
      await flow.press(LogicalKeyboardKey.arrowRight);
      expect(_viewerPageChip, findsOneWidget);
      expect(currentDetailPost(tester).id, 103);

      await flow.press(LogicalKeyboardKey.arrowLeft);
      expect(_viewerPageChip, findsNothing);
      expect(currentDetailPost(tester).id, 103);

      await flow.press(LogicalKeyboardKey.arrowRight);
      await flow.press(LogicalKeyboardKey.arrowRight);
      await flow.harness.pumpUntil(
        () => currentDetailPost(tester).id == 104,
        description: 'the viewer to land on the first post of page two',
      );
    },
  );

  testWidgets(
    'in swipe-up mode pulling up past the last post shows the page chip at '
    'the bottom and turns to the next page',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103)), (2, testPostRange(104, 106))],
        swipeMode: PostDetailsSwipeMode.vertical,
      );

      await flow.driver.openPost(103);
      await flow.harness.settle();
      final pages = find
          .descendant(
            of: postDetailsScaffold(),
            matching: find.byType(PageView),
          )
          .first;
      final gesture = await tester.startGesture(tester.getCenter(pages));
      for (var i = 0; i < 12; i++) {
        await gesture.moveBy(const Offset(0, -12));
        await tester.pump(const Duration(milliseconds: 16));
      }
      final chip = tester.getCenter(_viewerPageChip);
      expect(chip.dy, greaterThan(flow.viewport.height * 0.75));
      expect(chip.dx, closeTo(flow.viewport.width / 2, 1));
      expect(textMissingMaterial(), findsNothing);

      await gesture.up();
      await tester.pump();
      await flow.harness.pumpUntil(
        () => currentDetailPost(tester).id == 104,
        description: 'the viewer to land on the first post of page two',
      );
    },
  );

  testWidgets(
    'in paginated mode the viewer is locked while the next page loads with '
    'the toolbar shown, and going back mid-load leaves the grid on the new '
    'page',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103))],
      );
      final gate = flow.gatePage(2);

      final t = appStrings(tester);

      await flow.driver.openPost(103);
      final viewer = _viewerController(tester);
      await flow.press(LogicalKeyboardKey.keyO);
      expect(viewer.overlay.value, isFalse);
      await flow.pull(_Swipe.next);
      expect(
        find.text(t.infinite_scroll.loading_page(page: 2)),
        findsOneWidget,
      );
      expect(viewer.overlay.value, isTrue);
      expect(textMissingMaterial(), findsNothing);

      await flow.swipe(_Swipe.previous);
      await flow.pull(_Swipe.next);
      await flow.press(LogicalKeyboardKey.arrowRight);
      await flow.press(LogicalKeyboardKey.arrowRight);
      expect(currentDetailPost(tester).id, 103);
      expect(flow.listingPages, [1, 2]);

      await flow.driver.goBack();
      gate.completeSuccess(
        PostResult<Post>(posts: testPostRange(104, 106), total: 9, maxPage: 3),
      );
      await flow.harness.pumpUntil(
        () =>
            postController(tester).page == 2 &&
            !postController(tester).refreshing,
        description: 'the grid to settle on page two',
      );
      await flow.harness.settle();
      expect(flow.isOnScreen(postTile(104)), isTrue);
      expect(flow.listingPages, [1, 2]);
    },
  );

  testWidgets(
    'in paginated mode an empty next page keeps the viewer on the last post, '
    'puts the grid back on the page it came from, and stops offering more '
    'pages',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [
          (1, testPostRange(101, 103)),
          (2, const []),
          (1, testPostRange(101, 103)),
        ],
      );
      final grid = postController(tester);

      await flow.driver.openPost(103);
      await flow.pull(_Swipe.next);
      await flow.harness.pumpUntil(
        () => flow.listingPages.length == 3 && !grid.refreshing,
        description: 'page two to come back empty and the grid to return',
      );
      await flow.harness.settle();
      expect(grid.page, 1);
      expect(currentDetailPost(tester).id, 103);
      expect(
        find.text(appStrings(tester).infinite_scroll.nore_more_data),
        findsOneWidget,
      );

      await flow.pull(_Swipe.next);
      expect(_viewerPageChip, findsNothing);
      expect(flow.listingPages, [1, 2, 1]);

      final endNote = find.text(
        appStrings(tester).infinite_scroll.nore_more_data,
      );
      await flow.swipe(_Swipe.previous);
      await flow.swipe(_Swipe.next);
      expect(endNote, findsNothing);
      await flow.press(LogicalKeyboardKey.arrowRight);
      expect(currentDetailPost(tester).id, 103);
      expect(endNote, findsOneWidget);
    },
  );

  testWidgets(
    'in paginated mode turning to a page with fewer posts lands on its post '
    'and can turn back to the previous page',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [
          (1, testPostRange(101, 103)),
          (2, testPostRange(104, 104)),
          (1, testPostRange(101, 103)),
        ],
      );
      final grid = postController(tester);

      await flow.driver.openPost(103);
      await flow.pull(_Swipe.next);
      await flow.harness.pumpUntil(
        () => currentDetailPost(tester).id == 104,
        description: 'the viewer to land on the only post of page two',
      );

      await flow.pull(_Swipe.previous);
      await flow.harness.pumpUntil(
        () => currentDetailPost(tester).id == 103,
        description: 'the viewer to land on the last post of page one',
      );
      expect(grid.page, 1);
    },
  );

  testWidgets(
    'a page turn armed by the arrow key is cancelled, not taken, by a small '
    'drag on the post',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103)), (2, testPostRange(104, 106))],
      );

      await flow.driver.openPost(103);
      await flow.press(LogicalKeyboardKey.arrowRight);
      expect(_viewerPageChip, findsOneWidget);

      await flow.pull(_Swipe.previous, distance: 40);
      expect(_viewerPageChip, findsNothing);
      expect(currentDetailPost(tester).id, 103);
      expect(flow.listingPages, [1]);
    },
  );

  testWidgets(
    'in paginated mode the open info sheet blocks the page turn until it '
    'is closed',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103)), (2, testPostRange(104, 106))],
      );

      await flow.driver.openPost(103);
      await flow.openInfo();
      await flow.pull(_Swipe.next);
      expect(currentDetailPost(tester).id, 103);
      expect(flow.listingPages, [1]);

      await flow.closeInfo();
      await flow.pull(_Swipe.next);
      await flow.harness.pumpUntil(
        () => currentDetailPost(tester).id == 104,
        description: 'the viewer to land on the first post of page two',
      );
    },
  );

  testWidgets(
    'on desktop the last post shows a page pill that turns the page in one '
    'click, while the arrow key asks for a second press',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103)), (2, testPostRange(104, 106))],
        viewport: kDesktopViewport,
        platform: AppPlatform.macos,
      );
      final t = appStrings(tester);
      final hint = find.text(t.infinite_scroll.press_again_to_load);

      await flow.driver.openPost(103);
      await flow.press(LogicalKeyboardKey.arrowRight);
      expect(hint, findsOneWidget);
      expect(textMissingMaterial(), findsNothing);
      expect(currentDetailPost(tester).id, 103);

      await flow.press(LogicalKeyboardKey.arrowLeft);
      expect(hint, findsNothing);
      expect(currentDetailPost(tester).id, 103);

      await tester.tap(find.byIcon(Symbols.arrow_forward).last);
      await tester.pump();
      await flow.harness.pumpUntil(
        () => currentDetailPost(tester).id == 104,
        description: 'the viewer to land on the first post of page two',
      );
    },
  );

  testWidgets(
    'on desktop a touchpad pull past the last post shows only the pull badge, '
    'not the next-page button as well, and releasing turns the page',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103)), (2, testPostRange(104, 106))],
        viewport: kDesktopViewport,
        platform: AppPlatform.macos,
      );
      final t = appStrings(tester).infinite_scroll;
      final turnButton = find.descendant(
        of: find.byWidgetPredicate(
          (widget) => widget is PageNavButton && widget.edge == PageEdge.end,
        ),
        matching: find.byType(km.MaterialButton),
      );

      await flow.driver.openPost(103);
      expect(turnButton, findsOneWidget);

      final pages = find
          .descendant(
            of: postDetailsScaffold(),
            matching: find.byType(PageView),
          )
          .first;
      final gesture = await tester.startGesture(
        tester.getCenter(pages),
        kind: PointerDeviceKind.trackpad,
      );
      for (var pan = 0.0; pan > -kDesktopViewport.width * 0.4; pan -= 20) {
        await gesture.panZoomUpdate(
          tester.getCenter(pages),
          pan: Offset(pan, 0),
        );
        await tester.pump(const Duration(milliseconds: 16));
      }

      expect(_viewerPageChip, findsOneWidget);
      expect(find.text(t.page_label(page: 2)), findsOneWidget);
      expect(turnButton, findsNothing);

      await gesture.up();
      await tester.pump();
      await flow.harness.pumpUntil(
        () => currentDetailPost(tester).id == 104,
        description: 'the viewer to land on the first post of page two',
      );
    },
  );

  testWidgets(
    'on desktop turning the page with Enter on the next-page button leaves '
    'the arrows working on the new page',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103)), (2, testPostRange(104, 106))],
        viewport: kDesktopViewport,
        platform: AppPlatform.macos,
      );
      final keys = KeyboardFlowDriver(tester: tester, harness: flow.harness);
      final turnButton = find.byWidgetPredicate(
        (widget) => widget is PageNavButton && widget.edge == PageEdge.end,
      );

      await flow.driver.openPost(103);
      for (var i = 0; i < 60 && !keys.isFocusWithin(turnButton); i++) {
        await keys.tab();
      }
      expect(keys.isFocusWithin(turnButton), isTrue);

      await flow.press(LogicalKeyboardKey.enter);
      await flow.harness.pumpUntil(
        () => currentDetailPost(tester).id == 104,
        description: 'the viewer to land on the first post of page two',
      );
      await flow.press(LogicalKeyboardKey.arrowRight);
      expect(currentDetailPost(tester).id, 105);
    },
  );

  testWidgets(
    'on desktop keyboard focus reaches the next-page button on the last '
    'post, shows where it goes, and can leave it and come back',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103)), (2, testPostRange(104, 106))],
        viewport: kDesktopViewport,
        platform: AppPlatform.macos,
      );
      final keys = KeyboardFlowDriver(tester: tester, harness: flow.harness);
      final turnButton = find.byWidgetPredicate(
        (widget) => widget is PageNavButton && widget.edge == PageEdge.end,
      );
      final label = find.descendant(
        of: turnButton,
        matching: find.text(
          appStrings(tester).infinite_scroll.page_label(page: 2),
        ),
      );

      await flow.driver.openPost(103);
      expect(label, findsNothing);

      var visits = 0;
      var leftInBetween = false;
      for (var i = 0; i < 60 && visits < 2; i++) {
        await keys.tab();
        if (keys.isFocusWithin(turnButton)) {
          if (visits == 0 || leftInBetween) visits++;
          leftInBetween = false;
          expect(label, findsOneWidget);
        } else if (visits > 0) {
          leftInBetween = true;
        }
      }
      expect(visits, 2);

      await keys.arrow(TraversalDirection.left);
      expect(keys.isFocusWithin(turnButton), isFalse);
      await keys.arrow(TraversalDirection.right);
      expect(keys.isFocusWithin(turnButton), isTrue);
      expect(label, findsOneWidget);
      expect(currentDetailPost(tester).id, 103);
    },
  );

  testWidgets(
    'in paginated mode a page that fails to load can be retried from the '
    'viewer',
    (tester) async {
      final flow = await _mountPaginated(
        tester,
        pages: [(1, testPostRange(101, 103))],
      );
      flow.failPageTwoOnce();
      final t = appStrings(tester);

      await flow.driver.openPost(103);
      await flow.pull(_Swipe.next);
      await flow.harness.pumpUntilFound(find.text(t.generic.action.retry));
      expect(textMissingMaterial(), findsNothing);
      expect(currentDetailPost(tester).id, 103);

      await flow.driver.tapText(t.generic.action.retry, ensureVisible: true);
      await flow.harness.pumpUntil(
        () => currentDetailPost(tester).id == 104,
        description: 'the viewer to land on page two after retrying',
      );
    },
  );
}

List<TestPost> _tagged(int first, int last) => [
  for (var id = first; id <= last; id++)
    TestPost(id: id, tags: {'post_$id', 'shared'}),
];

PostDetailsPageViewController _viewerController(WidgetTester tester) => tester
    .widget<PostDetailsPageView>(find.byType(PostDetailsPageView))
    .controller!;

final _viewerPageChip = find.descendant(
  of: find.byType(PageTurnIndicator),
  matching: find.byType(PageTurnBadge),
);

Finder _tagChip(String tag) => find.byWidgetPredicate(
  (widget) => widget is RawTagChip && widget.text.replaceAll(' ', '_') == tag,
  description: 'tag chip $tag',
);

enum _Swipe { next, previous }

Future<_ViewerFlow> _mount(
  WidgetTester tester, {
  List<TestPost>? posts,
  FakeBooruBackend? backend,
  Settings? settings,
  Size viewport = kMobileViewport,
  AppPlatform platform = AppPlatform.unknown,
}) async {
  final effectiveBackend =
      backend ??
      (FakeBooruBackend(strictPostScripts: true, showTagsAndRelatedPosts: true)
        ..enqueuePosts(page: 1, posts: posts ?? testPostRange(101, 103))
        ..enqueuePosts(page: 2, posts: const []));
  final harness = await HeadlessAppHarness.mount(
    tester,
    booruBackend: effectiveBackend,
    runtime: effectiveBackend.createRuntime(
      settings: settings,
      platform: platform,
    ),
    viewportSize: viewport,
  );
  await harness.pumpUntilFound(postTile(101));
  return _ViewerFlow(tester, harness, viewport);
}

Future<_ViewerFlow> _mountPaginated(
  WidgetTester tester, {
  required List<(int, List<TestPost>)> pages,
  PostDetailsSwipeMode? swipeMode,
  SlideshowDirection? slideshowDirection,
  double slideshowInterval = 1,
  Size viewport = kMobileViewport,
  AppPlatform platform = AppPlatform.unknown,
}) {
  final backend = FakeBooruBackend(
    strictPostScripts: true,
    showTagsAndRelatedPosts: true,
  );
  for (final (page, posts) in pages) {
    backend.enqueuePostSuccess(
      siteUrl: backend.config.url,
      query: '',
      page: page,
      result: PostResult<Post>(posts: posts, total: 9, maxPage: 3),
    );
  }
  const settings = Settings.defaultSettings;
  return _mount(
    tester,
    backend: backend,
    viewport: viewport,
    platform: platform,
    settings: settings.copyWith(
      listing: settings.listing.copyWith(
        pageMode: PageMode.paginated,
        postsPerPage: 3,
      ),
      viewer: settings.viewer.copyWith(
        swipeMode: swipeMode,
        slideshowDirection: slideshowDirection,
        slideshowInterval: slideshowInterval,
      ),
    ),
  );
}

final class _ViewerFlow {
  _ViewerFlow(this.tester, this.harness, this.viewport);

  final WidgetTester tester;
  final HeadlessAppHarness harness;
  final Size viewport;

  AppFlowDriver get driver => harness.driver;

  Future<void> swipe(_Swipe direction) =>
      driver.swipeViewer(next: direction == _Swipe.next);

  Future<void> pull(
    _Swipe direction, {
    double distance = 200,
    Axis axis = Axis.horizontal,
  }) async {
    final pages = find
        .descendant(of: postDetailsScaffold(), matching: find.byType(PageView))
        .first;
    final signed = switch (direction) {
      _Swipe.next => -distance,
      _Swipe.previous => distance,
    };
    await tester.timedDrag(
      pages,
      switch (axis) {
        Axis.horizontal => Offset(signed, 0),
        Axis.vertical => Offset(0, signed),
      },
      const Duration(milliseconds: 800),
    );
    await tester.pump();
    await harness.settle();
  }

  Future<void> press(LogicalKeyboardKey key) async {
    await tester.sendKeyEvent(key);
    await tester.pump();
    await harness.settle();
  }

  List<int> get listingPages => harness.booruBackend.postRequests
      .where((r) => r.query.isEmpty)
      .map((r) => r.page)
      .toList();

  Finder get loadingMore => find.descendant(
    of: find.byType(PostFeedLoadStatus),
    matching: find.byType(CircularProgressIndicator),
  );

  FakeBooruPostGate gatePage(int page) => harness.booruBackend.enqueuePostGate(
    siteUrl: FakeBooruBackend.siteUrl,
    query: '',
    page: page,
  );

  void failPageTwoOnce() {
    harness.booruBackend
      ..enqueuePostFailure(
        siteUrl: FakeBooruBackend.siteUrl,
        query: '',
        page: 2,
        error: AppError(
          type: AppErrorType.cannotReachServer,
          message: 'page two unavailable',
        ),
      )
      ..enqueuePostSuccess(
        siteUrl: FakeBooruBackend.siteUrl,
        query: '',
        page: 2,
        result: PostResult<Post>(
          posts: testPostRange(104, 106),
          total: 9,
          maxPage: 3,
        ),
      );
  }

  Future<void> openGridPage(int page) async {
    final button = find.descendant(
      of: find.byType(PageSelector),
      matching: find.text('$page'),
    );
    await tester.ensureVisible(button);
    await tester.tap(button);
    await tester.pump();
    await harness.pumpUntil(
      () =>
          postController(tester).page == page &&
          !postController(tester).refreshing,
      description: 'the grid to show page $page',
    );
  }

  Future<void> startSlideshow() async {
    await tester.tap(
      find
          .descendant(
            of: postDetailsScaffold(),
            matching: find.byIcon(Icons.more_horiz),
          )
          .first,
    );
    await tester.pump();
    await harness.settle();
    final label = appStrings(tester).post.action.slideshow;

    final item = find.text(label).last;
    await tester.ensureVisible(item);
    await tester.tap(item);
    await tester.pump();
  }

  Future<void> waitForSlideshowToLeave(int id) => harness.pumpUntil(
    () => currentDetailPost(tester).id != id,
    description: 'slideshow to move past post $id',
  );

  Future<List<int>> nextSlides(int count) async {
    final seen = <int>[];
    for (var i = 0; i < count; i++) {
      await waitForSlideshowToLeave(currentDetailPost(tester).id);
      seen.add(currentDetailPost(tester).id);
    }
    return seen;
  }

  Future<void> openInfo() async {
    await tester.tap(find.byType(KurumiInfoCircleIcon).last);
    await tester.pump();
    await harness.settle();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> closeInfo() async {
    await tester.tap(find.byType(KurumiInfoCircleIcon).last);
    await tester.pump();
    await harness.settle();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> openTags() async {
    await openInfo();
    final header = find.ancestor(
      of: find.byType(RawTagsTileTitle),
      matching: find.byType(ListTile),
    );
    await tester.ensureVisible(header.first);
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(header.first);
    await tester.pump();
    await harness.settle();
    await tester.pump(const Duration(milliseconds: 500));
  }

  Future<void> openRelatedPost(int index) async {
    final tiles = find.descendant(
      of: find.byType(SliverPreviewPostGrid),
      matching: find.byType(ImageGridItem),
    );
    await tester.scrollUntilVisible(
      tiles.first,
      300,
      scrollable: find
          .descendant(
            of: find.byType(PostDetailsFullInfoSheet),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(tiles.at(index));
    await tester.pump();
    await tester.tap(tiles.at(index));
    await tester.pump();
    final id = fakeRelatedPosts[index].id;
    await harness.pumpUntil(
      () =>
          postDetailsScaffold().evaluate().isNotEmpty &&
          currentDetailPost(tester).id == id,
      description: 'details for related post $id',
    );
  }

  bool isOnScreen(Finder finder) {
    if (finder.evaluate().isEmpty) return false;
    final rect = tester.getRect(finder.first);
    final screen = Offset.zero & viewport;
    return screen.overlaps(rect) && rect.center.dy < viewport.height;
  }
}
