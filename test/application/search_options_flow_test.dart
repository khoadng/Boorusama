// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/search/options/types.dart';
import 'package:boorusama/core/search/search/src/widgets/desktop_search_bar.dart';

import 'support/app_flow_finders.dart';
import 'support/fake_booru_backend.dart';
import 'support/headless_app_harness.dart';
import 'support/keyboard_flow_driver.dart' show kDesktopViewport;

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
    'choosing a search option reloads the results with that option and '
    'keeps the options open',
    (tester) async {
      final app = await _SearchOptionsApp.mount(tester, options: [_order]);

      await app.harness.driver.openSearch();
      expect(app.optionsButton(), findsOneWidget);

      await app.harness.driver.submitSearch('cat');
      await app.harness.settle();
      final before = app.requestsFor('cat').length;
      expect(app.requestsFor('cat').last.searchOptions?.get('order'), isNull);

      await app.choose(current: 'Newest', next: 'Oldest');

      expect(app.requestsFor('cat').length, greaterThan(before));
      expect(app.requestsFor('cat').last.searchOptions?.get('order'), 'oldest');
      expect(find.text('Order'), findsOneWidget);
    },
  );

  testWidgets(
    'resetting the search options reloads the results without them',
    (tester) async {
      final app = await _SearchOptionsApp.mount(tester, options: [_order]);

      await app.harness.driver.openSearch();
      await app.harness.driver.submitSearch('cat');
      await app.harness.settle();
      expect(app.resetButton(), findsNothing);

      await app.choose(current: 'Newest', next: 'Oldest');
      final before = app.requestsFor('cat').length;
      await app.harness.driver.tapAndSettle(app.resetButton());
      await app.harness.settle();

      expect(app.requestsFor('cat').length, greaterThan(before));
      expect(app.requestsFor('cat').last.searchOptions?.get('order'), isNull);
      expect(app.resetButton(), findsNothing);
    },
  );

  testWidgets(
    'a profile whose engine has no search options shows no options button',
    (tester) async {
      final app = await _SearchOptionsApp.mount(tester);

      await app.harness.driver.openSearch();
      await app.harness.driver.submitSearch('cat');
      await app.harness.settle();

      expect(app.optionsButton(), findsNothing);
    },
  );

  testWidgets(
    'in the wide layout, choosing a search option next to the search bar '
    'reloads the home results with that option',
    (tester) async {
      final app = await _SearchOptionsApp.mount(
        tester,
        options: [_order],
        viewport: kDesktopViewport,
      );
      expect(
        find.descendant(
          of: find.byType(DesktopSearchbar),
          matching: app.optionsButton(),
        ),
        findsOneWidget,
      );
      final before = app.requestsFor('').length;

      await app.choose(current: 'Newest', next: 'Oldest');

      expect(app.requestsFor('').length, greaterThan(before));
      expect(app.requestsFor('').last.searchOptions?.get('order'), 'oldest');
    },
  );

  testWidgets(
    'the phone home feed offers no search options and sends none',
    (tester) async {
      final app = await _SearchOptionsApp.mount(tester, options: [_order]);

      expect(app.optionsButton(), findsNothing);
      expect(app.requestsFor('').last.searchOptions, isNull);
    },
  );
}

final class _SearchOptionsApp {
  _SearchOptionsApp._(this.tester, this.harness);

  static Future<_SearchOptionsApp> mount(
    WidgetTester tester, {
    List<SearchOptionDefinition>? options,
    Size viewport = kMobileViewport,
  }) async {
    final harness = await HeadlessAppHarness.mount(
      tester,
      booruBackend: FakeBooruBackend(searchOptions: options),
      viewportSize: viewport,
    );
    await harness.waitForListing(postId: 101);
    return _SearchOptionsApp._(tester, harness);
  }

  final WidgetTester tester;
  final HeadlessAppHarness harness;

  Finder optionsButton() => find.byTooltip(appStrings(tester).search.options);

  Finder resetButton() => find.text(appStrings(tester).generic.action.reset);

  List<FakeBooruPostRequest> requestsFor(String query) =>
      harness.booruBackend.postRequestsFor(query: query);

  Future<void> choose({required String current, required String next}) async {
    await harness.driver.tapAndSettle(optionsButton());
    await harness.driver.tapAndSettle(find.text(current).last);
    final requests = harness.booruBackend.postRequests.length;
    await harness.driver.tapAndSettle(find.text(next).last);
    await harness.pumpUntil(
      () => harness.booruBackend.postRequests.length > requests,
      description: 'results to reload with the chosen option',
    );
    await harness.settle();
  }
}
