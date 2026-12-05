// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import 'package:boorusama/core/posts/details/widgets.dart';
import 'package:boorusama/core/posts/listing/widgets.dart';
import 'package:boorusama/core/search/search/src/widgets/search_button.dart';
import 'package:boorusama/core/search/search/widgets.dart';

import 'support/headless_app_harness.dart';

void main() {
  testWidgets(
    'loads fake booru posts, filters them, and opens post details',
    (tester) async {
      final harness = await HeadlessAppHarness.mount(tester);
      final backend = harness.booruBackend;
      await harness.waitForListing();

      expect(
        backend.postRequests.last.resultIds,
        containsAll(<int>[101, 102]),
      );
      expect(find.byType(SliverPostGridImageGridItem), findsNWidgets(2));

      await harness.driver.openSearch();
      expect(find.byType(SearchPageScaffold), findsOneWidget);

      await harness.driver.addSearchTag('cat');
      await tester.tap(find.byType(SearchButton2));
      await tester.pump();
      await harness.pumpUntil(
        () {
          final ids = backend.postRequests.last.resultIds;
          return ids.length == 1 && ids.first == 101;
        },
      );

      await harness.pumpUntilFound(
        find.byType(SliverPostGridImageGridItem),
      );
      expect(find.byType(SliverPostGridImageGridItem), findsOneWidget);

      await harness.driver.addSearchTag('nonexistent_tag');
      await tester.tap(find.byType(SearchButton2));
      await tester.pump();
      await harness.pumpUntil(
        () =>
            backend.postRequests.last.resultIds.isEmpty &&
            find.byType(SliverPostGridImageGridItem).evaluate().isEmpty,
      );
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(SliverPostGridImageGridItem), findsNothing);
    },
  );

  testWidgets(
    'opens a known fake post in the real details flow',
    (tester) async {
      final harness = await HeadlessAppHarness.mount(tester);
      await harness.openFirstPost();

      expect(find.byType(PostDetailsPageScaffold), findsOneWidget);

      await tester.tap(find.byIcon(Symbols.home).last);
      await tester.pump();
      await harness.pumpUntilFound(
        find.byType(DefaultImageGridItem),
      );
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.byType(DefaultImageGridItem), findsNWidgets(2));
    },
  );
}
