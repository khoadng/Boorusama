import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

import 'package:boorusama/core/bookmarks/src/data/bookmark_convert.dart';
import 'package:boorusama/core/bookmarks/src/pages/bookmark_page.dart';
import 'package:boorusama/core/bookmarks/src/widgets/bookmark_appbar.dart';
import 'package:boorusama/core/configs/config/types.dart';
import 'package:boorusama/core/downloads/sidecar/types.dart';
import 'package:boorusama/core/posts/details_parts/widgets.dart';
import 'package:boorusama/core/posts/listing/widgets.dart';
import 'package:boorusama/core/posts/post/types.dart';
import 'package:boorusama/core/posts/sources/types.dart';

import '../support/boorusama_test_runtime.dart';

import 'support/app_flow_driver.dart';
import 'support/app_flow_finders.dart';
import 'support/application_test_store.dart';
import 'support/fake_booru_backend.dart';
import 'support/fake_image_dio.dart';
import 'support/headless_app_harness.dart';

void main() {
  testWidgets(
    'bookmarks a source post, opens its library details, and removes it',
    (tester) async {
      final backend = FakeBooruBackend(strictPostScripts: true);
      final post = _post(
        101,
        tags: const {'bookmark_marker', 'cat'},
        sourceUrl: 'https://source.test/a/101',
      );
      _queueHome(backend, backend.config.url, post);
      final store = ApplicationTestStore.withProfiles(backend.config);
      final harness = await _mount(tester, backend, store);

      await _waitForSourcePost(harness, 101);
      final driver = harness.driver;
      await driver.openPost(101);
      await _tapBookmark(tester);
      await harness.pumpUntil(
        () => store.bookmarkRepository.bookmarks.length == 1,
        description: 'post 101 bookmark to persist',
      );

      final saved = store.bookmarkRepository.bookmarks.single;
      expect(saved.postId, 101);
      expect(saved.booruId, backend.config.auth.booruIdHint);
      expect(saved.tags, contains('bookmark_marker'));
      expect(saved.realSourceUrl, 'https://source.test/a/101');
      expect(saved.sourceUrl, contains('headless.booru.test'));
      expect(saved.sourceUrl, contains('101'));

      await driver.goBack();
      await harness.pumpUntilFound(find.byType(PostGrid<Post>));
      await driver.openBookmarks();
      await harness.pumpUntilFound(
        bookmarkTile(postId: 101, booruId: saved.booruId),
      );
      await harness.settle();
      final tile = bookmarkTile(postId: 101, booruId: saved.booruId);
      final before = tester.getCenter(tile);
      final selection = tester
          .widget<PostGrid<BookmarkPost>>(find.byType(PostGrid<BookmarkPost>))
          .selectionModeController!;
      selection.enable(initialSelected: [0]);
      await harness.settle();
      expect(tester.getCenter(tile), before);
      selection.disable();
      await harness.settle();
      expect(tester.getCenter(tile), before);
      await driver.openBookmarkDetails(
        postId: 101,
        booruId: saved.booruId,
        sourceUrl: saved.sourceUrl,
      );
      final detailPost = currentDetailPost(tester) as BookmarkPost;
      expect(detailPost.bookmark.postId, 101);
      expect(detailPost.bookmark.tags, contains('bookmark_marker'));
      expect(detailPost.bookmark.realSourceUrl, 'https://source.test/a/101');

      await _tapBookmark(tester);
      await harness.pumpUntil(
        () => store.bookmarkRepository.bookmarks.isEmpty,
        description: 'removal from bookmark details to reach the repository',
      );
      await driver.goBack();
      await harness.pumpUntil(
        () => bookmarkTile(
          postId: 101,
          booruId: saved.booruId,
        ).evaluate().isEmpty,
        description: 'removed bookmark tile to leave the library',
      );
      expect(find.byType(BookmarkPage), findsOneWidget);

      await driver.goBack();
      await harness.pumpUntilFound(find.byType(PostGrid<Post>));
      await driver.openPost(101);
      expect(_bookmarkIcon(tester).fill, isNot(1));
    },
  );

  testWidgets(
    'downloading all bookmarks saves each into its own profile folder',
    (tester) async {
      final backend = FakeBooruBackend(strictPostScripts: true);
      final profileA = _withDownloadFolder(backend.config, '/folders/a');
      final profileB = _withDownloadFolder(
        backend.configB.copyWith(name: 'Second site'),
        '/folders/b',
      );
      final postA = _post(
        101,
        tags: const {'site_a_marker'},
        sourceUrl: 'https://source.test/site-a/101',
        imageUrl: 'https://images.test/site-a-101.png',
        md5: '0123456789abcdef0123456789abcdef',
      );
      final postB = _post(
        202,
        tags: const {'site_b_marker'},
        sourceUrl: 'https://source.test/site-b/202',
        imageUrl: 'https://images.test/site-b-202.png',
      );
      _queueHome(backend, profileA.url, postA);
      _queueHome(backend, profileB.url, postB);
      final store = ApplicationTestStore.withProfiles(
        profileA,
        additional: [profileB],
      );
      await store.settingsRepository.save(
        store.settings.copyWith(downloadSidecarFormat: SidecarFormat.json),
      );
      final downloads = MemoryDownloadService();
      final harness = await store.mount(
        tester,
        backend: backend,
        viewportSize: const Size(720, 1000),
        additionalOverrides: [deterministicImageDioOverride()],
        downloadService: downloads,
      );

      final driver = harness.driver;
      await _waitForSourcePost(harness, 101);
      await driver.openPost(101);
      await _tapBookmark(tester);
      await driver.goBack();
      await harness.pumpUntilFound(find.byType(PostGrid<Post>));
      await driver.selectProfile(profileB);
      await harness.pumpUntilFound(listingPostWithTag('site_b_marker'));
      await driver.openPost(202);
      await _tapBookmark(tester);
      await harness.pumpUntil(
        () => store.bookmarkRepository.bookmarks.length == 2,
        description: 'bookmarks from both sites to persist',
      );
      await driver.goBack();
      await harness.pumpUntilFound(find.byType(PostGrid<Post>));
      await driver.openBookmarks();
      for (final bookmark in store.bookmarkRepository.bookmarks) {
        await harness.pumpUntilFound(
          bookmarkTile(
            postId: bookmark.postId!,
            booruId: bookmark.booruId,
            sourceUrl: bookmark.sourceUrl,
          ),
        );
      }
      await harness.settle();
      await tester.tap(
        find.descendant(
          of: find.byType(BookmarkAppBar),
          matching: find.byType(KurumiPopupMenuButton),
        ),
      );
      final downloadAll = find.text('Download 2 bookmarks');
      await harness.pumpUntilFound(downloadAll);
      await tester.tap(downloadAll);
      await harness.pumpUntil(
        () => downloads.requests.length == 2,
        description: 'both bookmark downloads to start',
      );

      final folders = {
        for (final request in downloads.requests) request.url: request.path,
      };
      expect(folders, {
        'https://images.test/site-a-101.png': '/folders/a',
        'https://images.test/site-b-202.png': '/folders/b',
      });
      final requestA = downloads.requests.singleWhere(
        (r) => r.path == '/folders/a',
      );
      expect(requestA.sidecar?.postId, '101');
      expect(requestA.sidecar?.sourceHash?.value, postA.md5);
      expect(requestA.sidecar?.urls, ['https://source.test/site-a/101']);
      expect(requestA.filename, endsWith('.png'));
    },
  );

  testWidgets('bookmark library data survives an app remount', (
    tester,
  ) async {
    final backend = FakeBooruBackend(strictPostScripts: true);
    final post = _post(
      101,
      tags: const {'persisted_bookmark'},
      sourceUrl: 'https://source.test/persisted/101',
    );
    _queueHome(backend, backend.config.url, post);
    final store = ApplicationTestStore.withProfiles(backend.config);
    final harness = await _mount(tester, backend, store);

    await _waitForSourcePost(harness, 101);
    await harness.driver.openPost(101);
    await _tapBookmark(tester);
    await harness.pumpUntil(
      () => store.bookmarkRepository.bookmarks.length == 1,
      description: 'bookmark to be stored before remount',
    );
    final saved = store.bookmarkRepository.bookmarks.single;
    _queueHome(backend, backend.config.url, post);

    final remounted = await store.remount(tester, previous: harness);
    await _waitForSourcePost(remounted, 101);
    final driver = remounted.driver;
    await driver.openBookmarks();
    await driver.openBookmarkDetails(
      postId: 101,
      booruId: saved.booruId,
      sourceUrl: saved.sourceUrl,
    );

    expect(store.bookmarkRepository.bookmarks, hasLength(1));
    final restored = currentDetailPost(tester) as BookmarkPost;
    expect(restored.bookmark.postId, 101);
    expect(restored.bookmark.tags, contains('persisted_bookmark'));
    expect(restored.bookmark.sourceUrl, saved.sourceUrl);
  });

  testWidgets(
    'reopened details stay synchronized across remove and re-add',
    (tester) async {
      final backend = FakeBooruBackend(strictPostScripts: true);
      final post = _post(
        101,
        tags: const {'repeat_bookmark'},
        sourceUrl: 'https://source.test/repeat/101',
      );
      _queueHome(backend, backend.config.url, post);
      final store = ApplicationTestStore.withProfiles(backend.config);
      final harness = await _mount(tester, backend, store);

      await _waitForSourcePost(harness, 101);
      final driver = harness.driver;
      await driver.openPost(101);
      await _tapBookmark(tester);
      await harness.pumpUntil(
        () => store.bookmarkRepository.bookmarks.length == 1,
        description: 'first visit bookmark to persist',
      );

      await driver.goBack();
      await harness.pumpUntilFound(find.byType(PostGrid<Post>));
      await driver.openPost(101);
      expect(_bookmarkIcon(tester).fill, 1);
      await _tapBookmark(tester);
      await harness.pumpUntil(
        () => store.bookmarkRepository.bookmarks.isEmpty,
        description: 'removal from reopened details to persist',
      );
      expect(_bookmarkIcon(tester).fill, isNot(1));

      await _tapBookmark(tester);
      await harness.pumpUntil(
        () => store.bookmarkRepository.bookmarks.length == 1,
        description: 're-added bookmark to persist',
      );
      expect(store.bookmarkRepository.bookmarks.single.postId, 101);
      expect(store.bookmarkRepository.bookmarks, hasLength(1));
      expect(_bookmarkIcon(tester).fill, 1);
    },
  );

  testWidgets(
    'same numeric post IDs from two sites remain separate bookmarks',
    (tester) async {
      final backend = FakeBooruBackend(strictPostScripts: true);
      final profileB = backend.configB.copyWith(name: 'Second site');
      final postA = _post(
        101,
        tags: const {'site_a_marker'},
        sourceUrl: 'https://source.test/site-a/101',
        imageUrl: 'https://images.test/site-a-101.png',
      );
      final postB = _post(
        101,
        tags: const {'site_b_marker'},
        sourceUrl: 'https://source.test/site-b/101',
        imageUrl: 'https://images.test/site-b-101.png',
      );
      _queueHome(backend, backend.config.url, postA);
      _queueHome(backend, profileB.url, postB);
      _queueHome(backend, backend.config.url, postA);
      final store = ApplicationTestStore.withProfiles(
        backend.config,
        additional: [profileB],
      );
      final harness = await _mount(tester, backend, store);

      await _waitForSourcePost(harness, 101);
      final driver = harness.driver;
      await driver.openPost(101);
      await _tapBookmark(tester);
      await harness.pumpUntil(
        () => store.bookmarkRepository.bookmarks.length == 1,
        description: 'site A post 101 bookmark to persist',
      );
      final bookmarkA = store.bookmarkRepository.bookmarks.single;
      await driver.goBack();
      await harness.pumpUntilFound(find.byType(PostGrid<Post>));
      await driver.selectProfile(profileB);
      await harness.pumpUntilFound(listingPostWithTag('site_b_marker'));
      await driver.openPost(101);
      await _tapBookmark(tester);
      await harness.pumpUntil(
        () => store.bookmarkRepository.bookmarks.length == 2,
        description: 'site B post 101 bookmark to persist separately',
      );
      final bookmarkB = store.bookmarkRepository.bookmarks.singleWhere(
        (bookmark) => bookmark.tags.contains('site_b_marker'),
      );

      expect(bookmarkA.postId, bookmarkB.postId);
      expect(bookmarkA.booruId, bookmarkB.booruId);
      expect(bookmarkA.originalUrl, isNot(bookmarkB.originalUrl));
      expect(bookmarkA.sourceUrl, isNot(bookmarkB.sourceUrl));

      await driver.goBack();
      await harness.pumpUntilFound(find.byType(PostGrid<Post>));
      await driver.openBookmarks();
      await harness.pumpUntilFound(
        bookmarkTile(
          postId: 101,
          booruId: bookmarkA.booruId,
          sourceUrl: bookmarkA.sourceUrl,
        ),
      );
      await harness.pumpUntilFound(
        bookmarkTile(
          postId: 101,
          booruId: bookmarkB.booruId,
          sourceUrl: bookmarkB.sourceUrl,
        ),
      );
      expect(store.bookmarkRepository.bookmarks, hasLength(2));

      await driver.openBookmarkDetails(
        postId: 101,
        booruId: bookmarkB.booruId,
        sourceUrl: bookmarkB.sourceUrl,
      );
      final selectedB = currentDetailPost(tester) as BookmarkPost;
      expect(selectedB.bookmark.tags, contains('site_b_marker'));
      await _tapBookmark(tester);
      await harness.pumpUntil(
        () => store.bookmarkRepository.bookmarks.length == 1,
        description: 'site B bookmark to be removed independently',
      );
      expect(
        store.bookmarkRepository.bookmarks.single.sourceUrl,
        bookmarkA.sourceUrl,
      );

      await driver.goBack();
      await harness.pumpUntil(
        () => bookmarkTile(
          postId: 101,
          booruId: bookmarkB.booruId,
          sourceUrl: bookmarkB.sourceUrl,
        ).evaluate().isEmpty,
        description: 'removed site B bookmark tile to disappear',
      );
      expect(
        bookmarkTile(
          postId: 101,
          booruId: bookmarkA.booruId,
          sourceUrl: bookmarkA.sourceUrl,
        ),
        findsOneWidget,
      );

      await driver.goBack();
      await harness.pumpUntilFound(find.byType(PostGrid<Post>));
      await driver.selectProfile(backend.config);
      await harness.pumpUntilFound(listingPostWithTag('site_a_marker'));
      await driver.openPost(101);
      expect(
        (currentDetailPost(tester) as TestPost).tags,
        contains('site_a_marker'),
      );
      expect(_bookmarkIcon(tester).fill, 1);
    },
  );
  testWidgets(
    'swipes between bookmarks in the library viewer and keeps the current '
    'one on screen after removing it',
    (tester) async {
      final backend = FakeBooruBackend(strictPostScripts: true);
      backend
        ..enqueuePosts(
          siteUrl: backend.config.url,
          page: 1,
          posts: [
            _post(
              101,
              tags: const {'cat'},
              sourceUrl: 'https://s.test/101',
              imageUrl: 'https://images.test/a-101.png',
            ),
            _post(
              102,
              tags: const {'dog'},
              sourceUrl: 'https://s.test/102',
              imageUrl: 'https://images.test/a-102.png',
            ),
          ],
        )
        ..enqueuePosts(siteUrl: backend.config.url, page: 2, posts: const []);
      final store = ApplicationTestStore.withProfiles(backend.config);
      final harness = await _mount(tester, backend, store);
      final driver = harness.driver;

      await _waitForSourcePost(harness, 101);
      await driver.openPost(101);
      await _tapBookmark(tester);
      await harness.pumpUntil(
        () => store.bookmarkRepository.bookmarks.length == 1,
        description: 'bookmark 101 to persist',
      );
      await driver.swipeViewer(next: true);
      expect(currentDetailPost(tester).id, 102);
      await _tapBookmark(tester);
      await harness.pumpUntil(
        () => store.bookmarkRepository.bookmarks.length == 2,
        description: 'both bookmarks to persist',
      );

      await driver.goBack();
      await harness.pumpUntilFound(find.byType(PostGrid<Post>));
      await driver.openBookmarks();
      final opened = store.bookmarkRepository.bookmarks.firstWhere(
        (b) => b.postId == 102,
      );
      await driver.openBookmarkDetails(
        postId: 102,
        booruId: opened.booruId,
        sourceUrl: opened.sourceUrl,
      );
      await harness.settle();

      var towardOther = true;
      await driver.swipeViewer(next: towardOther);
      if (_bookmarkedPostId(tester) != 101) {
        towardOther = false;
        await driver.swipeViewer(next: towardOther);
      }
      expect(_bookmarkedPostId(tester), 101);

      await _tapBookmark(tester);
      await harness.pumpUntil(
        () => store.bookmarkRepository.bookmarks.length == 1,
        description: 'bookmark 101 to be removed from the viewer',
      );
      await harness.settle();
      expect(_bookmarkedPostId(tester), 101);

      await driver.swipeViewer(next: !towardOther);
      expect(_bookmarkedPostId(tester), 102);

      await driver.goBack();
      await harness.pumpUntil(
        () => bookmarkTile(
          postId: 101,
          booruId: opened.booruId,
        ).evaluate().isEmpty,
        description: 'removed bookmark tile to leave the library',
      );
      expect(
        bookmarkTile(postId: 102, booruId: opened.booruId),
        findsOneWidget,
      );
    },
  );

  for (final via in PostMenuOpener.values) {
    testWidgets(
      'bookmarks and unbookmarks a post from its grid menu by ${via.label}',
      (tester) async {
        final repository = MemoryBookmarkRepository();
        final harness = await HeadlessAppHarness.mount(
          tester,
          createRuntime: (backend) =>
              backend.createRuntime(bookmarkRepository: repository),
        );

        await harness.waitForListing(postId: 101);
        final strings = appStrings(tester).post.detail;

        await harness.driver.openPostMenu(101, via: via);
        await harness.driver.choosePostMenuAction(strings.add_to_bookmark);

        expect(repository.bookmarks, hasLength(1));

        final saved = repository.bookmarks.single;
        await harness.driver.openPostMenu(101, via: via);
        await harness.driver.choosePostMenuAction(strings.remove_from_bookmark);

        expect(repository.bookmarks, isEmpty);
        final undo = find.text(appStrings(tester).favorite_tags.undo);
        await harness.pumpUntilFound(undo);
        await tester.ensureVisible(undo);
        await tester.pump(const Duration(milliseconds: 350));
        await tester.tap(undo);
        await harness.pumpUntil(
          () => repository.bookmarks.isNotEmpty,
          description: 'Undo to restore the bookmark',
        );
        expect(repository.bookmarks.single.createdAt, saved.createdAt);
        expect(repository.bookmarks.single.tags, saved.tags);
        expect(repository.bookmarks.single.uniqueId, saved.uniqueId);
      },
    );
  }
}

int _bookmarkedPostId(WidgetTester tester) =>
    (currentDetailPost(tester) as BookmarkPost).bookmark.postId ?? -1;

Future<HeadlessAppHarness> _mount(
  WidgetTester tester,
  FakeBooruBackend backend,
  ApplicationTestStore store,
) => store.mount(
  tester,
  backend: backend,
  viewportSize: const Size(720, 1000),
  additionalOverrides: [deterministicImageDioOverride()],
);

BooruConfig _withDownloadFolder(BooruConfig config, String folder) =>
    BooruConfig.fromJson({
      ...config.toJson(),
      'customDownloadLocation': folder,
    });

TestPost _post(
  int id, {
  required Set<String> tags,
  required String sourceUrl,
  String? imageUrl,
  String md5 = '',
}) => TestPost(
  id: id,
  md5: md5,
  tags: tags,
  source: RawWebSource(
    faviconUrl: null,
    url: sourceUrl,
    uri: Uri.parse(sourceUrl),
  ),
  thumbnailImageUrl: imageUrl ?? '',
  sampleImageUrl: imageUrl ?? '',
  originalImageUrl: imageUrl ?? '',
);

void _queueHome(FakeBooruBackend backend, String siteUrl, TestPost post) =>
    backend
      ..enqueuePosts(siteUrl: siteUrl, page: 1, posts: [post])
      ..enqueuePosts(siteUrl: siteUrl, page: 2, posts: const []);

Future<void> _waitForSourcePost(
  HeadlessAppHarness harness,
  int id,
) => harness.pumpUntil(
  () => find
      .byWidgetPredicate(
        (widget) =>
            widget is SliverPostGridImageGridItem &&
            widget.post is! BookmarkPost &&
            widget.post.id == id,
      )
      .evaluate()
      .isNotEmpty,
  description: 'source post $id to render',
);

Future<void> _tapBookmark(WidgetTester tester) async {
  final bookmarkButton = find.descendant(
    of: find.byType(BookmarkPostButton),
    matching: find.byIcon(Symbols.bookmark),
  );
  await tester.tap(bookmarkButton);
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 100));
}

Icon _bookmarkIcon(WidgetTester tester) => tester.widget<Icon>(
  find.descendant(
    of: find.byType(BookmarkPostButton),
    matching: find.byIcon(Symbols.bookmark),
  ),
);
