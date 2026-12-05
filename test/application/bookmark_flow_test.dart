// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import 'package:boorusama/core/posts/details_parts/widgets.dart';

import '../support/boorusama_test_runtime.dart';
import 'support/app_flow_driver.dart';
import 'support/app_flow_finders.dart';
import 'support/headless_app_harness.dart';

void main() {
  testWidgets(
    'bookmarks and unbookmarks a post through the details UI',
    (tester) async {
      final repository = MemoryBookmarkRepository();
      final harness = await HeadlessAppHarness.mount(
        tester,
        createRuntime: (backend) =>
            backend.createRuntime(bookmarkRepository: repository),
      );

      await harness.openFirstPost();

      final bookmarkButton = find.descendant(
        of: find.byType(BookmarkPostButton),
        matching: find.byIcon(Symbols.bookmark),
      );
      await tester.tap(bookmarkButton);
      await harness.settle();

      expect(repository.bookmarks, hasLength(1));
      expect(find.byIcon(Symbols.bookmark), findsOneWidget);

      await tester.tap(bookmarkButton);
      await harness.settle();

      expect(repository.bookmarks, isEmpty);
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

        await harness.driver.openPostMenu(101, via: via);
        await harness.driver.choosePostMenuAction(strings.remove_from_bookmark);

        expect(repository.bookmarks, isEmpty);
      },
    );
  }
}
