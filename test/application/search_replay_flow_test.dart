// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show IconButton, ListTile, MaterialButton;

// Project imports:
import 'package:boorusama/core/search/histories/providers.dart';
import 'package:boorusama/core/search/histories/src/widgets/search_history_section.dart';
import 'package:boorusama/core/search/options/types.dart';
import 'package:boorusama/core/search/search/src/widgets/desktop_search_bar.dart';
import 'package:boorusama/core/search/search/src/widgets/search_button.dart';
import 'package:boorusama/core/search/search/src/widgets/search_page_scaffold.dart';
import 'package:boorusama/core/search/selected_tags/types.dart';

import 'support/app_flow_finders.dart';
import 'support/fake_booru_backend.dart';
import 'support/headless_app_harness.dart';
import 'support/keyboard_flow_driver.dart' show kDesktopViewport;

import '../support/fakes/memory_repositories.dart';

const _order = PickOneSearchOption(
  key: 'order',
  label: 'Order',
  defaultValue: 'newest',
  choices: [
    SearchOptionChoice(value: 'newest', label: 'Newest'),
    SearchOptionChoice(value: 'oldest', label: 'Oldest'),
  ],
);

void main() {
  testWidgets(
    'history storage failure can be retried without restarting search',
    (tester) async {
      var attempts = 0;
      final store = MemorySearchHistoryRepository();
      await store.addHistory(
        'retried',
        queryType: QueryType.simple,
        booruTypeName: 'danbooru',
        siteUrl: 'headless.booru.test',
      );
      final harness = await HeadlessAppHarness.mount(
        tester,
        additionalOverrides: [
          searchHistoryRepoProvider.overrideWith((_) {
            if (++attempts == 1) throw Exception('injected');
            return store;
          }),
        ],
      );
      await harness.waitForListing(postId: 101);
      await harness.driver.openSearch();
      final strings = appStrings(tester);
      await harness.pumpUntilFound(
        find.text(strings.search.history.unavailable),
      );
      await harness.driver.tapText(strings.generic.action.retry);
      await harness.pumpUntilFound(find.text('retried'));
      expect(attempts, 2);
      expect(find.text(strings.search.history.unavailable), findsNothing);
    },
  );

  for (final wide in [true, false]) {
    for (final (engine, site, options) in const [
      ('hydrus', 'other.test', SearchOptionValues.empty),
      ('hydrus', 'other.test', SearchOptionValues({'files': 'abc123'})),
      ('danbooru', 'other.test', SearchOptionValues({'order': 'oldest'})),
      (
        'danbooru',
        'headless.booru.test',
        SearchOptionValues({'order': 'oldest', 'unsupported': 'x'}),
      ),
    ]) {
      final layout = wide ? 'wide home' : 'phone results';
      final kind = options.isEmpty ? 'without options' : 'with options';
      testWidgets(
        'History from $site ($engine $kind) on $layout stays local until submit',
        (tester) async {
          final history = MemorySearchHistoryRepository();
          await history.addHistory(
            '["private_term"]',
            queryType: QueryType.list,
            booruTypeName: engine,
            siteUrl: site,
            options: options,
          );

          final harness = await HeadlessAppHarness.mount(
            tester,
            booruBackend: FakeBooruBackend(searchOptions: [_order]),
            viewportSize: wide ? kDesktopViewport : kMobileViewport,
            createRuntime: (backend) =>
                backend.createRuntime(searchHistoryRepository: history),
          );
          await harness.waitForListing(postId: 101);
          if (wide) {
            await tester.tap(
              find.descendant(
                of: find.byType(DesktopSearchbar),
                matching: find.byType(EditableText),
              ),
            );
          } else {
            await harness.driver.openSearch();
            await harness.driver.submitSearch('first');
            await harness.settle();
            await harness.driver.tapAndSettle(
              find
                  .descendant(
                    of: find.byType(DefaultTrailingSearchButton),
                    matching: find.byType(IconButton),
                  )
                  .last,
            );
          }
          await harness.settle();
          final entry = find.ancestor(
            of: find.descendant(
              of: find.byType(SearchHistorySection),
              matching: find.text('private_term'),
            ),
            matching: find.byType(ListTile),
          );
          expect(entry, findsOneWidget);
          final backend = harness.booruBackend;
          final before = backend.postRequests.length;
          await harness.driver.tapAndSettle(entry, ensureVisible: true);
          await harness.settle();
          final newQueries = backend.postRequests
              .skip(before)
              .where((r) => r.query.contains('private_term'))
              .map((r) => (r.siteUrl, r.query, r.searchOptions?.encode()))
              .toList();
          expect(
            newQueries,
            isEmpty,
            reason: 'A history tap only edits the pending search.',
          );
          final submit = wide
              ? find.descendant(
                  of: find.byType(DesktopSearchbar),
                  matching: find.byType(MaterialButton),
                )
              : find.byType(SearchButton2);
          await harness.driver.tapAndSettle(submit);
          await harness.settle();
          final request = backend.postRequests
              .skip(before)
              .firstWhere(
                (r) => r.query.contains('private_term'),
              );
          expect(request.query, wide ? 'private_term' : 'first private_term');
          expect(
            request.searchOptions ?? SearchOptionValues.empty,
            site == 'headless.booru.test'
                ? const SearchOptionValues({'order': 'oldest'})
                : SearchOptionValues.empty,
          );
        },
      );
    }
  }
}
