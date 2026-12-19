import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialButton;

import 'package:boorusama/core/home/src/widgets/home_search_bar.dart';
import 'package:boorusama/core/search/search/src/types/search_bar_position.dart';
import 'package:boorusama/core/search/search/src/widgets/desktop_search_bar.dart';
import 'package:boorusama/core/search/search/src/widgets/search_app_bar.dart';
import 'package:boorusama/core/search/search/src/widgets/search_button.dart';
import 'package:boorusama/core/search/search/src/widgets/search_controller.dart';
import 'package:boorusama/core/search/search/src/widgets/selected_tag_chip.dart';
import 'package:boorusama/core/search/suggestions/tag_suggestion_items.dart';
import 'package:boorusama/core/settings/types.dart';
import 'package:boorusama/core/tags/metatag/providers.dart';
import 'package:boorusama/core/tags/metatag/types.dart';
import 'package:boorusama/core/tags/metatag/widgets.dart';

import 'support/app_flow_finders.dart';
import 'support/fake_booru_backend.dart';
import 'support/headless_app_harness.dart';

void main() {
  testWidgets(
    'editing the score field keeps the comparison and tapping a chip reopens the picker',
    (tester) async {
      final harness = await _mountScore(tester, TestPhone.portrait);
      final field = find.descendant(
        of: find.byType(MetatagValuePanel),
        matching: find.byType(EditableText),
      );
      InheritedSearchPageController.of(tester.element(_searchField))
          .tapRawMetaTag('score');
      await harness.pumpUntilFound(field);
      await tester.tap(field);
      await tester.enterText(field, '37');
      await harness.settle();
      expect(
        tester.widget<EditableText>(_searchField).controller.text,
        'score:>=37',
      );
      await tester.tap(find.text('Add'));
      final chip = find.byType(SelectedTagChip);
      await harness.pumpUntilFound(chip);
      await harness.settle();
      expect(
        tester.widget<SelectedTagChip>(chip).tagSearchItem.originalTag,
        'score:>=37',
      );
      final beforeEdit = harness.booruBackend.postRequests.length;
      await tester.tap(chip);
      await harness.pumpUntilFound(field);
      await harness.settle();
      expect(tester.widget<EditableText>(field).controller.text, '37');
      await tester.tap(field);
      await tester.enterText(field, '42');
      await tester.pump();
      await harness.settle();
      await tester.tap(
        find.descendant(
          of: find.byType(MetatagValuePanel),
          matching: find.text('Save'),
        ),
      );
      await harness.settle();
      expect(
        tester.widget<SelectedTagChip>(chip).tagSearchItem.originalTag,
        'score:>=42',
      );
      expect(harness.booruBackend.postRequests, hasLength(beforeEdit));
      await tester.tap(find.byType(SearchButton2));
      await harness.pumpUntil(
        () => harness.booruBackend.postRequests.last.query == 'score:>=42',
      );
      await harness.settle();
    },
  );

  for (final wide in [false, true]) {
    testWidgets(
      'saving a score refreshes active results on ${wide ? "tablet" : "phone"}',
      (tester) async {
        final harness = await _mountScore(
          tester,
          wide ? TestPhone.largeLandscape : TestPhone.portrait,
        );
        if (wide) {
          await harness.pumpUntilFound(find.text('score'));
          await tester.tap(find.text('score'));
        } else {
          InheritedSearchPageController.of(tester.element(_searchField))
              .tapRawMetaTag('score');
        }
        final panel = find.byType(MetatagValuePanel);
        final number = find.descendant(
          of: panel,
          matching: find.byType(EditableText),
        );
        final chip = find.byType(SelectedTagChip);
        Future<void> setScore(String value, String action) async {
          await harness.pumpUntilFound(number);
          await harness.settle();
          await tester.tap(number);
          await tester.enterText(number, value);
          await harness.settle();
          await tester.tap(
            find.descendant(of: panel, matching: find.text(action)),
          );
          await harness.settle();
          expect(
            tester.widget<SelectedTagChip>(chip).tagSearchItem.originalTag,
            'score:>=$value',
          );
        }

        await setScore('37', 'Add');
        await tester.tap(
          wide
              ? find
                    .descendant(
                      of: find.byType(DesktopSearchbar),
                      matching: find.byType(MaterialButton),
                    )
                    .first
              : find.byType(SearchButton2),
        );
        await harness.pumpUntil(
          () => harness.booruBackend.postRequests.last.query == 'score:>=37',
        );
        await harness.settle();
        await tester.tap(chip);
        await setScore('52', 'Save');
        await harness.pumpUntil(
          () => harness.booruBackend.postRequests.last.query == 'score:>=52',
        );
        await harness.settle();
      },
    );
  }

  testWidgets('score comparisons preserve typed numbers and commit presets', (
    tester,
  ) async {
    final harness = await _mountScore(tester, TestPhone.portrait);
    await tester.enterText(_searchField, 'score:27');
    await harness.pumpUntilFound(find.text('Exactly'));
    await tester.tap(find.text('Exactly'));
    await harness.settle();
    await tester.tap(find.text('At least'));
    await harness.settle();
    await harness.pumpUntilFound(find.text('score:>=50'));
    expect(
      tester.widget<EditableText>(_searchField).controller.text,
      'score:>=27',
    );
    await tester.tap(find.text('score:>=50'));
    await harness.pumpUntilFound(find.byType(SelectedTagChip));
    expect(
      tester
          .widget<SelectedTagChip>(find.byType(SelectedTagChip))
          .tagSearchItem
          .originalTag,
      'score:>=50',
    );
    await harness.settle();
    await tester.tap(find.byType(SearchButton2));
    await harness.pumpUntil(
      () => harness.booruBackend.postRequests.last.query == 'score:>=50',
    );
    await harness.settle();
  });

  testWidgets(
    'score stepper and Add work above the keyboard on a small phone',
    (tester) async {
      final harness = await _mountScore(tester, TestPhone.smallPortrait);
      InheritedSearchPageController.of(tester.element(_searchField))
          .tapRawMetaTag('score');
      await harness.pumpUntilFound(find.text('At least 10 points'));
      expect(
        tester.widget<EditableText>(_searchField).controller.text,
        'score:>=',
      );
      expect(
        harness.keyboard.coveredTargets({
          'comparison': find.text('At least'),
          'add': find.text('Add'),
          'first preset': find.text('At least 10 points'),
        }),
        isEmpty,
      );
      await tester.tap(find.byTooltip('More'));
      await harness.pumpUntilFound(find.text('11'));
      expect(
        tester.widget<EditableText>(_searchField).controller.text,
        'score:>=11',
      );
      await tester.enterText(_searchField, 'score:<0');
      await harness.pumpUntilFound(find.text('Less than'));
      await tester.tap(find.byTooltip('Fewer'));
      await harness.pumpUntilFound(find.text('-1'));
      await tester.tap(find.text('Add'));
      await harness.pumpUntilFound(find.byType(SelectedTagChip));
      expect(
        tester
            .widget<SelectedTagChip>(find.byType(SelectedTagChip))
            .tagSearchItem
            .originalTag,
        'score:<-1',
      );
      await harness.settle();
      await tester.tap(find.byType(SearchButton2));
      await harness.pumpUntil(
        () => harness.booruBackend.postRequests.last.query == 'score:<-1',
      );
      await harness.settle();
    },
  );

  final cases = [
    for (final phone in [
      TestPhone.smallPortrait,
      TestPhone.portrait,
      TestPhone.landscape,
    ])
      for (final position in SearchBarPosition.values)
        (phone: phone, position: position),
  ];

  for (final c in cases) {
    testWidgets(
      'search stays usable above the keyboard on a ${c.phone} with the '
      'search bar at the ${c.position.name}',
      (tester) async {
        final harness = await _mountSearch(tester, c.phone, c.position);
        final keyboard = harness.keyboard;

        await _focusSearchField(harness);
        await tester.enterText(_searchField, 'ca');
        await harness.pumpUntilFound(_suggestion('cat'));
        await harness.settle();
        expect(keyboard.isShown, isTrue);
        expect(
          keyboard.coveredTargets({
            'the search field': _searchField,
            'the first suggestion': _suggestion('cat'),
            'the suggestion list': find.byType(TagSuggestionItems),
          }),
          isEmpty,
          reason: 'while typing',
        );

        await tester.tap(_suggestion('cat'));
        await harness.pumpUntilFound(find.byType(SelectedTagChip));
        await harness.settle();
        expect(
          keyboard.coveredTargets({
            'the search field': _searchField,
            'the selected tag': find.byType(SelectedTagChip),
            'the search button': find.byType(SearchButton2),
          }),
          isEmpty,
          reason: 'after picking a suggestion',
        );

        await tester.tap(find.byType(SearchButton2));
        await harness.waitForListing(postId: 101);
        expect(keyboard.isShown, isFalse);
        expect(
          keyboard.coveredTargets({
            'the search bar': find.byType(SearchAppBar),
            'the first result': postTile(101),
          }),
          isEmpty,
          reason: 'after searching',
        );
        if (c.position == SearchBarPosition.bottom) {
          expect(
            keyboard.gapAbove(find.byType(SearchAppBar)),
            moreOrLessEquals(0, epsilon: 0.5),
            reason: 'the bottom search bar should return to the screen edge',
          );
        }
      },
    );
  }
  testWidgets(
    'large-screen search stays usable above the keyboard on a wide phone',
    (tester) async {
      final harness = await _mountHome(tester, TestPhone.largeLandscape);
      final keyboard = harness.keyboard;
      final field = find.descendant(
        of: find.byType(DesktopSearchbar),
        matching: find.byType(EditableText),
      );

      await tester.tap(field);
      await harness.pumpUntil(
        () => keyboard.isShown,
        description: 'keyboard to open',
      );
      await tester.enterText(field, 'ca');
      await harness.pumpUntilFound(_suggestion('cat'));
      await harness.settle();
      expect(
        keyboard.coveredTargets({
          'the search field': field,
          'the first suggestion': _suggestion('cat'),
          'the suggestion list': find.byType(TagSuggestionItems),
        }),
        isEmpty,
        reason: 'while typing',
      );

      await tester.tap(_suggestion('cat'));
      await harness.pumpUntilFound(find.byType(SelectedTagChip));
      await harness.settle();
      expect(
        keyboard.coveredTargets({
          'the search field': field,
          'the selected tag': find.byType(SelectedTagChip),
        }),
        isEmpty,
        reason: 'after picking a suggestion',
      );
    },
  );

  for (final position in SearchBarPosition.values) {
    testWidgets(
      'rotating with the keyboard open keeps the typed search usable with the '
      'search bar at the ${position.name}',
      (tester) async {
        final harness = await _mountSearch(
          tester,
          TestPhone.portrait,
          position,
        );
        final keyboard = harness.keyboard;
        await _focusSearchField(harness);
        await tester.enterText(_searchField, 'ca');
        await harness.pumpUntilFound(_suggestion('cat'));

        for (final phone in [TestPhone.landscape, TestPhone.portrait]) {
          keyboard
            ..phone = phone
            ..apply();
          await harness.settle();

          expect(
            tester.widget<EditableText>(_searchField).controller.text,
            'ca',
          );
          expect(
            keyboard.coveredTargets({
              'the search field': _searchField,
              'the suggestion list': find.byType(TagSuggestionItems),
            }),
            isEmpty,
            reason: 'after rotating to a $phone',
          );
          if (position == SearchBarPosition.bottom) {
            expect(
              keyboard.gapAbove(find.byType(SearchAppBar)),
              moreOrLessEquals(0, epsilon: 0.5),
              reason: 'the search bar should sit on the keyboard on a $phone',
            );
          }
        }
      },
    );
  }
}

final _searchField = find.descendant(
  of: find.byType(SearchAppBar),
  matching: find.byType(EditableText),
);

Finder _suggestion(String tag) => find.descendant(
  of: find.byType(TagSuggestionItems),
  matching: find.text(tag),
);

Future<HeadlessAppHarness> _mountSearch(
  WidgetTester tester,
  TestPhone phone,
  SearchBarPosition position,
) async {
  final harness = await _mountHome(tester, phone, position: position);

  await tester.tap(find.byType(HomeSearchBar));
  await harness.pumpUntilFound(_searchField);
  await harness.settle();

  return harness;
}

Future<HeadlessAppHarness> _mountHome(
  WidgetTester tester,
  TestPhone phone, {
  SearchBarPosition position = SearchBarPosition.top,
}) async {
  final backend = FakeBooruBackend()
    ..autocompleteTags.addAll([
      'cat',
      for (var i = 1; i < 30; i++) 'cat_$i',
    ]);
  final harness = await HeadlessAppHarness.mount(
    tester,
    booruBackend: backend,
    phone: phone,
    runtime: backend.createRuntime(
      settings: Settings.defaultSettings.copyWith(
        searchBarPosition: position,
      ),
    ),
  );
  await harness.waitForListing(postId: 101);
  return harness;
}

Future<void> _focusSearchField(HeadlessAppHarness harness) async {
  if (!harness.tester.testTextInput.isVisible) {
    await harness.tester.tap(_searchField);
  }
  await harness.pumpUntil(
    () => harness.keyboard.isShown,
    description: 'keyboard to open',
  );
  await harness.settle();
}

Future<HeadlessAppHarness> _mountScore(
  WidgetTester tester,
  TestPhone phone,
) async {
  final harness = await HeadlessAppHarness.mount(
    tester,
    phone: phone,
    additionalOverrides: [
      userMetatagsProvider.overrideWith(_TestMetatags.new),
      metatagCatalogProvider.overrideWith(
        (ref, config) => MetatagCatalog.fromYaml(const {
          'groups': {
            'filter': [
              {
                'name': 'score',
                'value': {'type': 'number'},
              },
            ],
          },
        }),
      ),
    ],
  );
  await harness.waitForListing(postId: 101);
  if (find.byType(HomeSearchBar).evaluate().isNotEmpty) {
    await tester.tap(find.byType(HomeSearchBar));
  }
  await harness.pumpUntilFound(_searchField);
  await _focusSearchField(harness);
  return harness;
}

class _TestMetatags extends UserMetatagsNotifier {
  @override
  Future<List<String>> build(UserMetatagStore arg) async => ['score'];
}
