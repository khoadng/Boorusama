// Dart imports:
import 'dart:convert';

// Flutter imports:
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

// Project imports:
import 'package:boorusama/boorus/gelbooru/tags/query_language.dart';
import 'package:boorusama/boorus/hydrus/tags/query_language.dart';
import 'package:boorusama/boorus/zerochan/tags/query_language.dart';
import 'package:boorusama/core/boorus/booru/types.dart';
import 'package:boorusama/core/bulk_downloads/src/pages/create_download_options_sheet.dart';
import 'package:boorusama/core/search/options/types.dart';
import 'package:boorusama/core/search/saved/providers.dart';
import 'package:boorusama/core/search/histories/widgets.dart';
import 'package:boorusama/core/search/queries/types.dart';
import 'package:boorusama/core/search/saved/types.dart';
import 'package:boorusama/core/search/search/src/widgets/favorite_tags_section.dart';
import 'package:boorusama/core/search/search/src/widgets/quick_search_text_field.dart';
import 'package:boorusama/core/search/search/src/widgets/search_button.dart';
import 'package:boorusama/core/search/search/src/widgets/selected_tag_chip.dart';
import 'package:boorusama/core/search/search/src/widgets/selected_tag_list.dart';
import 'package:boorusama/core/search/selected_tags/types.dart';
import 'package:boorusama/core/tags/favorites/src/pages/create_favorite_list_sheet.dart';
import 'package:boorusama/core/tags/favorites/src/pages/favorite_picker_sheet.dart';
import 'package:boorusama/core/tags/favorites/src/pages/favorite_transfer_sheets.dart';
import 'package:boorusama/core/tags/favorites/types.dart';
import 'package:boorusama/core/tags/favorites/widgets.dart';

import '../support/boorusama_test_runtime.dart';
import '../support/fakes/memory_repositories.dart';
import 'support/fake_booru_backend.dart';
import 'support/app_flow_driver.dart';
import 'support/app_flow_finders.dart';
import 'support/headless_app_harness.dart';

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
  testWidgets('retry opens the real store after favorites fail to load', (
    tester,
  ) async {
    final factory = _RetryFavoriteStore();
    final harness = await HeadlessAppHarness.mount(
      tester,
      additionalOverrides: [
        savedSearchRepositoryFactoryProvider.overrideWithValue(factory),
      ],
    );
    await harness.waitForListing(postId: 101);
    await harness.driver.openSearch();
    final strings = appStrings(tester);
    await harness.pumpUntilFound(find.text(strings.favorite_tags.unavailable));
    await harness.driver.tapText(strings.generic.action.retry);
    await harness.pumpUntilFound(find.text('recovered'));
    expect(factory.attempts, 2);
    expect(find.text(strings.favorite_tags.unavailable), findsNothing);
  });

  testWidgets('a filtered clipboard export excludes other sites', (
    tester,
  ) async {
    final clipboard = _mockClipboard(tester);
    final flow = await _FavoriteFlow.mount(
      tester,
      saved: const [
        SavedSearchDraft(tags: ['here'], siteUrl: _site),
        SavedSearchDraft(tags: ['public']),
        SavedSearchDraft(tags: ['private_elsewhere'], siteUrl: 'other.test'),
      ],
    );
    await flow.openFavoritesPage();
    await flow.openPageMenu();
    final strings = appStrings(tester);
    await flow.driver.tapText(strings.settings.backup_and_restore.export);
    await flow.confirmSheet(
      find.byType(FavoriteExportSheet),
      strings.post.action.copy,
    );
    await flow.waitForToast();
    expect(clipboard.text, isNot(contains('private_elsewhere')));
    expect(
      FavoriteImport.parse(clipboard.text!).drafts.map((e) => e.query),
      unorderedEquals(['here', 'public']),
    );
  });

  testWidgets(
    'a bulk job requires consent to discard the selected search options',
    (tester) async {
      final flow = await _FavoriteFlow.mount(tester, options: [_order]);
      await flow.driver.openSearch();
      await flow.chooseOption(current: 'Newest', next: 'Oldest');
      await flow.driver.addSearchTag('cat');
      final strings = appStrings(tester);
      Future<void> openDialog() async {
        await flow.openQueryMenu();
        await flow.driver.tapText(strings.sideMenu.bulk_download);
        expect(
          find.text(strings.bulk_downloads.tags_only_title),
          findsOneWidget,
        );
        expect(find.text('Order: Oldest'), findsOneWidget);
        expect(find.byType(CreateDownloadOptionsSheet), findsNothing);
      }

      await openDialog();
      await flow.driver.tapText(strings.generic.action.cancel);
      expect(find.byType(CreateDownloadOptionsSheet), findsNothing);
      await openDialog();
      await flow.driver.tapText(strings.bulk_downloads.tags_only_confirm);
      await flow.harness.pumpUntilFound(
        find.byType(CreateDownloadOptionsSheet),
      );
    },
  );

  testWidgets(
    'removing a search with two scopes asks which favorite to delete',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        saved: const [
          SavedSearchDraft(
            tags: ['cat'],
            siteUrl: _site,
            booruTypeName: 'danbooru',
          ),
          SavedSearchDraft(tags: ['cat'], booruTypeName: 'danbooru'),
        ],
      );
      await flow.driver.openSearch();
      await flow.driver.addSearchTag('cat');
      await flow.openQueryMenu();
      final strings = appStrings(tester).favorite_tags;
      await flow.driver.tapText(strings.picker.remove);
      expect(find.text('cat · $_site'), findsOneWidget);
      expect(find.text('cat · ${strings.everywhere}'), findsOneWidget);
      await flow.driver.tapText('cat · ${strings.everywhere}');
      await flow.harness.pumpUntilFound(find.byType(KurumiDialog));
      await flow.driver.tapText(strings.picker.remove);
      await flow.waitForToast();
      expect(flow.searches.single.siteUrl, _site);
    },
  );

  testWidgets(
    'creates and removes a favorite through the favorites page',
    (tester) async {
      final repository = MemorySavedSearchRepository();
      final harness = await HeadlessAppHarness.mount(
        tester,
        createRuntime: (backend) => backend.createRuntime(
          savedSearchRepository: repository,
        ),
      );

      await harness.driver.tapAndSettle(find.byIcon(Symbols.menu).first);
      await tester.tap(find.byIcon(Symbols.tag).last);
      await tester.pump();
      await harness.pumpUntilFound(find.byType(FavoriteTagsPage));
      await harness.settle();

      await harness.driver.tapAndSettle(
        find.descendant(
          of: find.byType(FavoriteTagsPage),
          matching: find.byIcon(Symbols.add),
        ),
      );

      expect(
        find.text(appStrings(tester).favorite_tags.title),
        findsWidgets,
      );
      final header = find.descendant(
        of: _picker,
        matching: find.byType(KurumiBottomSheetHeader),
      );
      expect(tester.widget<KurumiBottomSheetHeader>(header).onConfirm, isNull);
      await tester.enterText(_queryField, '   ');
      await tester.pump();
      expect(tester.widget<KurumiBottomSheetHeader>(header).onConfirm, isNull);
      await tester.enterText(_queryField, 'cat');
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: _picker,
          matching: find.byTooltip(appStrings(tester).generic.action.save),
        ),
      );
      await harness.pumpUntil(() => repository.searches.isNotEmpty);
      await harness.settle();

      expect(repository.searches.single.tags, ['cat']);
      expect(find.text('cat'), findsOneWidget);
      final row = find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString() == '_ListTile',
      );
      expect(row, findsOneWidget);
      await harness.driver.tapAndSettle(
        find.descendant(
          of: row,
          matching: find.byType(KurumiPopupMenuButton),
        ),
      );
      expect(find.byType(KurumiPopupMenuItem), findsNWidgets(3));
      await tester.tap(find.byType(KurumiPopupMenuItem).last);
      await harness.pumpUntil(() => repository.searches.isEmpty);
      await harness.settle();
      await tester.pump(const Duration(seconds: 5));
      await harness.settle();

      expect(find.text('cat'), findsNothing);
    },
  );

  final labelCases = [
    (labels: ['animals'], shown: true, user: 'already uses labels'),
    (labels: <String>[], shown: false, user: 'has no labels'),
  ];
  for (final c in labelCases) {
    testWidgets(
      'search ${c.shown ? 'shows' : 'hides'} the favorite label filter when '
      'the user ${c.user}',
      (tester) async {
        final flow = await _FavoriteFlow.mount(
          tester,
          favorites: {'cat': c.labels},
        );
        await flow.driver.openSearch();
        await flow.harness.pumpUntilFound(find.text('cat'));

        expect(
          find.byType(FavoriteTagLabelSelectorField),
          c.shown ? findsOneWidget : findsNothing,
        );
      },
    );
  }

  testWidgets('a new favorite stays in the selected search collection', (
    tester,
  ) async {
    final flow = await _FavoriteFlow.mount(
      tester,
      favorites: {
        'cat': ['animals'],
      },
    );
    await flow.driver.openSearch();
    await flow.harness.pumpUntilFound(find.text('cat'));
    await flow.driver.tapAndSettle(find.byType(FavoriteTagLabelSelectorField));
    await flow.driver.tapText('animals');
    await flow.driver.addSearchTag('dog');
    await flow.driver.tapAndSettle(
      find.byTooltip(appStrings(tester).favorite_tags.save_search),
    );
    await flow.harness.pumpUntilFound(_picker);
    expect(_checkedLists(tester), ['animals']);
    await flow.saveInPicker();
    await flow.harness.pumpUntil(() => flow.searches.length == 2);
    await flow.waitForToast();
    expect(flow.collectionsOf('dog'), ['animals']);
  });

  testWidgets('tapping a collection opens its favorite searches', (
    tester,
  ) async {
    final flow = await _FavoriteFlow.mount(
      tester,
      favorites: {
        'cat': ['animals'],
        'winter': ['seasons'],
      },
    );
    await flow.openFavoritesPage();
    await flow.driver.tapAndSettle(
      find.byTooltip(appStrings(tester).favorite_tags.manage_labels),
    );
    await flow.driver.tapText('animals');
    await flow.harness.pumpUntilFound(find.text('cat'));
    expect(find.text('winter'), findsNothing);
  });

  testWidgets('the search star saves the full query and shows the site', (
    tester,
  ) async {
    final flow = await _FavoriteFlow.mount(tester);
    await flow.driver.openSearch();
    await flow.driver.addSearchTag('cat');
    await flow.driver.addSearchTag('-dog');
    final strings = appStrings(tester).favorite_tags;
    await flow.driver.tapAndSettle(find.byTooltip(strings.save_search));
    await flow.harness.pumpUntilFound(_picker);
    expect(
      find.descendant(of: _picker, matching: find.text(_site)),
      findsOneWidget,
    );
    await flow.saveInPicker();
    await flow.harness.pumpUntil(() => flow.searches.isNotEmpty);
    await flow.waitForToast();
    expect(flow.searches.single.tags, ['cat', '-dog']);
    expect(flow.searches.single.siteUrl, _site);
    expect(find.byTooltip(strings.picker.remove), findsOneWidget);
  });

  testWidgets(
    'saving a multi-tag search to a new list from the query menu keeps each '
    'tag and the site it was saved on',
    (tester) async {
      final flow = await _FavoriteFlow.mount(tester);
      await flow.driver.openSearch();
      await flow.driver.addSearchTag('cat');
      await flow.driver.addSearchTag('-dog');

      await flow.openQueryMenu();
      await flow.driver.tapText(
        appStrings(tester).favorite_tags.save_search,
      );
      await flow.harness.pumpUntilFound(_picker);
      expect(
        find.text(appStrings(tester).favorite_tags.shared_site),
        findsOneWidget,
      );
      await flow.tapInPicker(appStrings(tester).favorite_tags.picker.new_list);
      await flow.harness.pumpUntilFound(_createListSheet);
      await tester.enterText(
        find.descendant(
          of: _createListSheet,
          matching: find.byType(EditableText),
        ),
        'animals',
      );
      await tester.pump();
      await flow.driver.tapAndSettle(
        find.descendant(
          of: _createListSheet,
          matching: find.byTooltip(appStrings(tester).generic.action.ok),
        ),
      );
      expect(_checkedLists(tester), ['animals']);
      await flow.saveInPicker();
      await flow.harness.pumpUntil(() => flow.searches.isNotEmpty);

      await flow.waitForToast();

      final saved = flow.searches.single;
      expect(saved.tags, ['cat', '-dog']);
      expect(saved.collections, ['animals']);
      expect(saved.siteUrl, _site);
    },
  );

  testWidgets('saving a selected tag that contains a space keeps the space', (
    tester,
  ) async {
    final flow = await _FavoriteFlow.mount(tester, tagsContainSpaces: true);
    await flow.driver.openSearch();
    await flow.driver.addSearchTag('samus aran');

    await flow.openQueryMenu();
    await flow.driver.tapText(appStrings(tester).favorite_tags.save_search);
    await flow.harness.pumpUntilFound(_picker);
    await flow.saveInPicker();
    await flow.harness.pumpUntil(() => flow.searches.isNotEmpty);
    await flow.waitForToast();

    expect(flow.searches.single.tags, ['samus aran']);
  });

  final saveCases = [
    (checked: ['artists', 'daily'], description: 'to every checked list'),
    (checked: <String>[], description: 'without a list when none is checked'),
  ];
  for (final c in saveCases) {
    testWidgets('saving a search saves it ${c.description}', (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        favorites: {
          'cat': ['artists', 'daily'],
        },
      );
      await flow.driver.openSearch();
      await flow.driver.addSearchTag('dog');

      await flow.openQueryMenu();
      await flow.driver.tapText(
        appStrings(tester).favorite_tags.save_search,
      );
      await flow.harness.pumpUntilFound(_picker);
      for (final list in c.checked) {
        await flow.tapInPicker(list);
      }
      expect(_picker, findsOneWidget);
      await flow.saveInPicker();
      await flow.harness.pumpUntil(() => flow.searches.length == 2);
      await flow.waitForToast();

      expect(
        flow.searches.firstWhere((e) => e.query == 'dog').collections,
        unorderedEquals(c.checked),
      );
      expect(_picker, findsNothing);
    });
  }

  testWidgets(
    'closing the picker with a checked collection asks before discarding it',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        favorites: {
          'cat': ['artists'],
        },
      );
      await flow.driver.openSearch();
      await flow.driver.addSearchTag('dog');

      await flow.openQueryMenu();
      await flow.driver.tapText(
        appStrings(tester).favorite_tags.save_search,
      );
      await flow.harness.pumpUntilFound(_picker);
      await flow.tapInPicker('artists');
      await flow.driver.tapAndSettle(
        find.descendant(
          of: _picker,
          matching: find.byTooltip(appStrings(tester).generic.action.cancel),
        ),
      );

      expect(_picker, findsOneWidget);
      await flow.driver.tapText(
        appStrings(tester).booru.unsaved_changes_discard,
      );

      expect(_picker, findsNothing);
      expect(flow.searches.map((e) => e.query), ['cat']);
    },
  );

  testWidgets(
    'the picker scrolls to collections below the fold on a phone',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        viewport: kMobileViewport,
        favorites: {
          for (var i = 0; i < 30; i++) 'tag_$i': ['collection_$i'],
        },
      );
      await flow.driver.openSearch();
      await flow.driver.addSearchTag('dog');
      await flow.openQueryMenu();
      await flow.driver.tapText(
        appStrings(tester).favorite_tags.save_search,
      );
      await flow.harness.pumpUntilFound(_picker);

      final last = find.descendant(
        of: _picker,
        matching: find.text('collection_0'),
      );
      await tester.scrollUntilVisible(
        last,
        200,
        scrollable: find
            .descendant(
              of: _picker,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is Scrollable &&
                    widget.axisDirection == AxisDirection.down,
              ),
            )
            .first,
      );
      await flow.tapInPicker('collection_0');

      expect(_checkedLists(tester), ['collection_0']);
    },
  );

  testWidgets(
    'folding a collection group hides its favorites, and the grouping and '
    'folding stay when the page is reopened',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        favorites: {
          'cat': ['animals'],
          'blue_archive': ['games'],
        },
      );
      await flow.openFavoritesPage();
      await flow.driver.tapText(
        appStrings(tester).favorite_tags.filter.no_group,
      );
      await flow.driver.tapText(
        appStrings(tester).favorite_tags.filter.by_label,
      );
      expect(find.text('cat'), findsOneWidget);

      await flow.driver.tapText('ANIMALS');
      expect(find.text('cat'), findsNothing);
      expect(find.text('blue_archive'), findsOneWidget);

      await tester.pageBack();
      await flow.harness.settle();
      await flow.openFavoritesPage();

      expect(find.text('cat'), findsNothing);
      expect(find.text('ANIMALS'), findsOneWidget);
    },
  );

  final removeCases = [
    (confirm: true, kept: <String>[]),
    (confirm: false, kept: ['cat']),
  ];
  for (final c in removeCases) {
    testWidgets(
      'removing a saved search from the query menu '
      '${c.confirm ? 'deletes it once confirmed' : 'keeps it when cancelled'}',
      (tester) async {
        final flow = await _FavoriteFlow.mount(
          tester,
          favorites: {
            'cat': ['daily'],
          },
        );
        await flow.driver.openSearch();
        await flow.driver.addSearchTag('cat');

        await flow.openQueryMenu();
        await flow.driver.tapText(
          appStrings(tester).favorite_tags.picker.remove,
        );
        await flow.harness.pumpUntilFound(find.byType(KurumiDialog));
        await flow.driver.tapText(
          c.confirm
              ? appStrings(tester).favorite_tags.picker.remove
              : appStrings(tester).generic.action.cancel,
        );
        if (c.confirm) {
          await flow.harness.pumpUntil(() => flow.searches.isEmpty);
          await flow.waitForToast();
        }

        expect(flow.searches.map((e) => e.query), c.kept);
        expect(_picker, findsNothing);
      },
    );
  }

  testWidgets(
    'editing a favorite from the favorites page renames it and keeps its '
    'checked lists',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        favorites: {
          'cat': ['daily'],
        },
      );
      await flow.openFavoritesPage();
      await flow.driver.tapAndSettle(
        find.descendant(
          of: find.ancestor(
            of: find.text('cat'),
            matching: find.byType(ListTile),
          ),
          matching: find.byType(KurumiPopupMenuButton),
        ),
      );
      await flow.driver.tapText(appStrings(tester).generic.action.edit);
      await flow.harness.pumpUntilFound(_picker);
      expect(_checkedLists(tester), ['daily']);

      await tester.enterText(_queryField, 'cat_ears');
      await tester.pump();
      await flow.saveInPicker();
      await flow.harness.pumpUntil(
        () => flow.searches.single.query == 'cat_ears',
      );
      await flow.waitForToast();

      expect(flow.searches.single.collections, ['daily']);
    },
  );

  final operatorCases = ['-dog', '~dog'];
  for (final tag in operatorCases) {
    testWidgets(
      'favoriting the selected search tag $tag saves it as typed',
      (tester) async {
        final flow = await _FavoriteFlow.mount(tester);
        await flow.driver.openSearch();
        await flow.driver.addSearchTag(tag);

        await tester.longPress(find.byType(SelectedTagChip));
        await tester.pump();
        await flow.harness.pumpUntilFound(find.byType(KurumiContextMenuTile));
        await flow.driver.tapText(
          appStrings(tester).favorite_tags.save_search,
        );
        await flow.harness.pumpUntilFound(_picker);
        await flow.saveInPicker();
        await flow.harness.pumpUntil(() => flow.searches.isNotEmpty);
        await flow.waitForToast();

        expect(flow.searches.single.tags, [tag]);
      },
    );
  }

  final copyCases = [
    (typed: '-blue_hair', tagsContainSpaces: false, copied: 'blue_hair'),
    (typed: '-blue hair', tagsContainSpaces: false, copied: 'blue_hair'),
    (typed: 'samus aran', tagsContainSpaces: true, copied: 'samus aran'),
  ];
  for (final c in copyCases) {
    testWidgets(
      'copying the selected search tag "${c.typed}" copies "${c.copied}" when '
      'the site ${c.tagsContainSpaces ? 'has' : 'does not have'} spaces in its tags',
      (tester) async {
        final clipboard = _mockClipboard(tester);
        final flow = await _FavoriteFlow.mount(
          tester,
          tagsContainSpaces: c.tagsContainSpaces,
        );
        await flow.driver.openSearch();
        await flow.driver.addSearchTag(c.typed);

        await tester.longPress(find.byType(SelectedTagChip));
        await tester.pump();
        await flow.harness.pumpUntilFound(find.byType(KurumiContextMenuTile));
        await flow.driver.tapText(appStrings(tester).tags.actions.copy_single);
        await flow.waitForToast();

        expect(clipboard.text, c.copied);
      },
    );
  }

  testWidgets(
    'exporting everything and importing it on another device keeps names, '
    'options, sites and collections',
    (tester) async {
      final clipboard = _mockClipboard(tester);
      final source = await _FavoriteFlow.mount(
        tester,
        favorites: {
          'cat': ['animals'],
        },
        saved: [
          const SavedSearchDraft(
            name: 'oldest cats',
            tags: ['cat', 'rating:general'],
            options: SearchOptionValues({'order': 'oldest'}),
            siteUrl: _site,
            collections: ['daily'],
          ),
        ],
      );
      await source.openFavoritesPage();
      await source.openPageMenu();
      await source.driver.tapText(
        appStrings(tester).settings.backup_and_restore.export,
      );
      await source.confirmSheet(
        find.byType(FavoriteExportSheet),
        appStrings(tester).post.action.copy,
      );
      await source.waitForToast();
      await source.harness.teardown();

      final target = await _FavoriteFlow.mount(
        tester,
        favorites: {
          'cat': ['pets'],
        },
      );
      await target.importText(clipboard.text!);
      expect(
        find.text(appStrings(tester).favorite_tags.transfer.already_saved),
        findsOneWidget,
      );
      await target.confirmSheet(
        find.byType(FavoriteImportSheet),
        appStrings(tester).settings.backup_and_restore.import,
      );
      await target.waitForToast();

      final cat = target.searches.singleWhere((e) => e.query == 'cat');
      expect(cat.collections, unorderedEquals(['pets', 'animals']));
      final named = target.searches.singleWhere((e) => e.name != null);
      expect(named.name, 'oldest cats');
      expect(named.tags, ['cat', 'rating:general']);
      expect(named.options.get('order'), 'oldest');
      expect(named.siteUrl, _site);
      expect(named.collections, ['daily']);
    },
  );

  testWidgets(
    'a favorites file exported before favorites became searches still '
    'imports, shown everywhere',
    (tester) async {
      final flow = await _FavoriteFlow.mount(tester);
      await flow.importText(
        jsonEncode({
          'version': 1,
          'data': [
            {
              'name': 'cat',
              'createdAt': '2025-01-01T00:00:00.000',
              'labels': ['pets'],
              'queryType': 'null',
            },
            {
              'name': 'rating:general order:score',
              'labels': null,
              'queryType': 'simple',
            },
          ],
        }),
      );
      await flow.confirmSheet(
        find.byType(FavoriteImportSheet),
        appStrings(tester).settings.backup_and_restore.import,
      );
      await flow.waitForToast();

      final cat = flow.searches.singleWhere((e) => e.query == 'cat');
      expect(cat.collections, ['pets']);
      final raw = flow.searches.singleWhere((e) => e.query != 'cat');
      expect(raw.tags, ['rating:general order:score']);
      for (final search in flow.searches) {
        expect(search.isEverywhere, isTrue);
        expect(search.name, isNull);
        expect(search.options.isEmpty, isTrue);
      }
    },
  );

  testWidgets(
    'the import preview scrolls to favorites below the fold on a phone',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        viewport: kMobileViewport,
      );
      await flow.openFavoritesPage();
      await flow.openPageMenu();
      await flow.driver.tapText(
        appStrings(tester).settings.backup_and_restore.import,
      );
      final sheet = find.byType(FavoriteImportSheet);
      expect(
        find.ancestor(of: sheet, matching: find.byType(Dialog)),
        findsNothing,
      );
      await tester.enterText(
        find.descendant(of: sheet, matching: find.byType(EditableText)),
        [for (var i = 0; i < 40; i++) 'tag_$i'].join(' '),
      );
      await flow.harness.settle();

      final last = find.descendant(of: sheet, matching: find.text('tag_39'));
      await tester.scrollUntilVisible(
        last,
        200,
        scrollable: find
            .descendant(of: sheet, matching: find.byType(Scrollable))
            .last,
      );

      expect(
        tester.getRect(last).bottom,
        lessThanOrEqualTo(
          tester.view.physicalSize.height / tester.view.devicePixelRatio,
        ),
      );
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'importing a plain tag list adds each word as a favorite',
    (tester) async {
      final flow = await _FavoriteFlow.mount(tester);
      await flow.importText('cat  dog cat');
      await flow.confirmSheet(
        find.byType(FavoriteImportSheet),
        appStrings(tester).settings.backup_and_restore.import,
      );
      await flow.waitForToast();

      expect(
        flow.searches.map((t) => t.query),
        unorderedEquals(['cat', 'dog']),
      );
    },
  );

  testWidgets(
    'a favorite saved from a search with a changed option shows that option '
    'on its pill and brings it back when tapped',
    (tester) async {
      final flow = await _FavoriteFlow.mount(tester, options: [_order]);
      await flow.driver.openSearch();
      await flow.chooseOption(current: 'Newest', next: 'Oldest');
      await flow.driver.addSearchTag('cat');
      await flow.saveSearchAsFavorite();
      expect(flow.searches.single.options.get('order'), 'oldest');
      await flow.closeSearch();

      await flow.driver.openSearch();
      expect(flow.inSection('Order: Oldest'), findsOneWidget);
      await flow.tapPill('cat');
      await flow.runSearch('cat');

      expect(flow.selectedTags(), ['cat']);
      expect(
        flow.harness.booruBackend
            .postRequestsFor(query: 'cat')
            .last
            .searchOptions
            ?.get('order'),
        'oldest',
      );
    },
  );

  testWidgets(
    'opening a favorite with a changed option from the favorites page searches '
    'with that option and records it in the search history',
    (tester) async {
      final history = MemorySearchHistoryRepository();
      final flow = await _FavoriteFlow.mount(
        tester,
        options: [_order],
        searchHistoryRepository: history,
        saved: [
          const SavedSearchDraft(
            tags: ['cat'],
            options: SearchOptionValues({'order': 'oldest'}),
            siteUrl: _site,
            booruTypeName: 'danbooru',
          ),
        ],
      );
      await flow.openFavoritesPage();
      await flow.driver.tapAndSettle(flow.onPage('cat'));
      await flow.harness.pumpUntil(
        () =>
            flow.harness.booruBackend
                .postRequestsFor(query: 'cat')
                .isNotEmpty &&
            history.historiesForTest.isNotEmpty,
      );

      expect(
        flow.harness.booruBackend
            .postRequestsFor(query: 'cat')
            .last
            .searchOptions
            ?.get('order'),
        'oldest',
      );
      expect(history.historiesForTest.single.options.get('order'), 'oldest');
      expect(tester.testTextInput.isVisible, isFalse);

      for (var i = 0; i < 2; i++) {
        await tester.binding.handlePopRoute();
        await flow.harness.settle();
      }
      await flow.driver.openSearch();
      expect(
        find.descendant(
          of: find.byType(SearchHistorySection),
          matching: find.text('Order: Oldest'),
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets(
    'naming a favorite shows the name on its pill and both the name and the '
    'query on the favorites page',
    (tester) async {
      final flow = await _FavoriteFlow.mount(tester);
      await flow.driver.openSearch();
      await flow.driver.addSearchTag('cat');
      await flow.driver.addSearchTag('-dog');
      await flow.saveSearchAsFavorite(name: 'only cats');

      expect(flow.inSection('only cats'), findsOneWidget);
      expect(flow.inSection('cat -dog'), findsNothing);
      await flow.tapPill('only cats');
      expect(flow.selectedTags(), ['cat', '-dog']);

      await flow.closeSearch();
      await flow.openFavoritesPage();
      expect(flow.onPage('only cats'), findsOneWidget);
      expect(flow.onPage('cat -dog'), findsOneWidget);
    },
  );

  testWidgets(
    "a favorite saved on another site is not offered on this site's search "
    'but is listed on the favorites page under all sites',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        onSecondSite: true,
        saved: [
          const SavedSearchDraft(
            tags: ['cat'],
            siteUrl: _site,
          ),
        ],
      );
      await flow.driver.openSearch();
      expect(flow.inSection('cat'), findsNothing);
      await flow.closeSearch();

      await flow.openFavoritesPage();
      expect(flow.onPage('cat'), findsNothing);
      await flow.driver.tapText(
        appStrings(tester).favorite_tags.filter.this_site,
      );
      await flow.driver.tapText(
        appStrings(tester).favorite_tags.filter.all_sites,
      );

      expect(flow.onPage('cat'), findsOneWidget);
    },
  );

  testWidgets(
    'favorite tags saved before the update become favorites on every site '
    'with their collections, and tapping one adds what it added before',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        favorites: {
          'cat': ['animals'],
          'blue eyes': [],
        },
        raw: {
          'rating:general order:score': ['daily'],
        },
      );
      await flow.driver.openSearch();

      expect(flow.inSection('cat'), findsOneWidget);
      await flow.tapPill('rating:general order:score');
      await flow.tapPill('blue eyes');

      expect(flow.selectedTags(), ['rating:general order:score', 'blue_eyes']);
      expect(
        {for (final e in flow.searches) e.query: e.collections.join()},
        {
          'cat': 'animals',
          'blue eyes': '',
          'rating:general order:score': 'daily',
        },
      );
      expect(flow.searches.every((e) => e.isEverywhere), isTrue);
    },
  );
  testWidgets(
    'favorites carried over from before the update are not brought back or '
    'duplicated after restarting the app',
    (tester) async {
      final old = MemoryFavoriteTagRepository();
      await old.create(name: 'cat');
      await old.create(name: 'dog');
      final store = MemorySavedSearchRepository();

      final first = await _FavoriteFlow.mount(
        tester,
        oldFavorites: old,
        repository: store,
      );
      await first.openFavoritesPage();
      await first.driver.tapAndSettle(first.rowMenu('cat'));
      await first.driver.tapText(appStrings(tester).generic.action.delete);
      await first.harness.pumpUntil(
        () => first.onPage('cat').evaluate().isEmpty,
      );
      await first.waitForToast();
      await first.harness.teardown();

      final second = await _FavoriteFlow.mount(
        tester,
        oldFavorites: old,
        repository: store,
      );
      await second.openFavoritesPage();

      expect(second.rowTitles(), ['dog']);
    },
  );

  testWidgets(
    'favorites carried over from before the update stay in the order they '
    'were added',
    (tester) async {
      final old = MemoryFavoriteTagRepository();
      await old.createFrom([
        for (final (name, year) in [
          ('apple', 2022),
          ('mango', 2023),
          ('zebra', 2021),
        ])
          FavoriteTag(
            name: name,
            createdAt: DateTime.utc(year),
            updatedAt: null,
            labels: null,
          ),
      ]);

      final flow = await _FavoriteFlow.mount(tester, oldFavorites: old);
      await flow.openFavoritesPage();

      expect(flow.rowTitles(), ['mango', 'apple', 'zebra']);
    },
  );

  testWidgets(
    'naming a carried-over favorite from its edit sheet does not change '
    'what tapping it adds',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        favorites: {
          'blue eyes': ['daily'],
        },
      );
      await flow.openFavoritesPage();
      await flow.driver.tapAndSettle(flow.rowMenu('blue eyes'));
      await flow.driver.tapText(appStrings(tester).generic.action.edit);
      await flow.harness.pumpUntilFound(_picker);
      await tester.enterText(_nameField, 'Eyes');
      await tester.pump();
      await flow.saveInPicker();
      await flow.harness.pumpUntil(() => flow.searches.single.name == 'Eyes');
      await flow.waitForToast();
      await tester.pageBack();
      await flow.harness.settle();

      await flow.driver.openSearch();
      await flow.tapPill('Eyes');

      expect(flow.selectedTags(), ['blue_eyes']);
    },
  );

  testWidgets(
    'adding a search on the favorites page that is already a favorite keeps '
    'one entry with its collections',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        favorites: {
          'cat': ['animals'],
        },
      );
      await flow.openFavoritesPage();
      await flow.driver.tapAndSettle(
        find.descendant(
          of: find.byType(FavoriteTagsPage),
          matching: find.byIcon(Symbols.add),
        ),
      );
      await tester.enterText(_queryField, 'cat');
      await tester.pump();
      await flow.saveInPicker();
      await flow.waitForToast();

      expect(flow.searches.single.collections, ['animals']);
    },
  );

  testWidgets(
    'editing a favorite to match an existing favorite on the same site merges '
    'them and keeps all collections instead of creating a duplicate',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        saved: [
          const SavedSearchDraft(
            tags: ['cat'],
            siteUrl: _site,
            booruTypeName: 'danbooru',
            collections: ['animals'],
          ),
          const SavedSearchDraft(
            tags: ['dog'],
            siteUrl: _site,
            booruTypeName: 'danbooru',
            collections: ['pets'],
          ),
        ],
      );
      await flow.openFavoritesPage();
      await flow.openEditorFor('dog');
      await tester.enterText(_queryField, 'cat');
      await tester.pump();
      await flow.saveInPicker();
      await flow.harness.pumpUntil(() => flow.searches.length == 1);
      await flow.waitForToast();

      expect(flow.searches.single.tags, ['cat']);
      expect(
        flow.searches.single.collections,
        unorderedEquals(['animals', 'pets']),
      );
    },
  );

  testWidgets(
    'tapping undo twice quickly after deleting a favorite brings back only '
    'one copy',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        saved: [
          const SavedSearchDraft(tags: ['cat'], siteUrl: _site),
        ],
      );
      await flow.openFavoritesPage();
      await flow.driver.tapAndSettle(flow.rowMenu('cat'));
      await flow.driver.tapText(appStrings(tester).generic.action.delete);
      final undo = find.text(appStrings(tester).favorite_tags.undo);
      await flow.harness.pumpUntilFound(undo);

      await tester.tap(undo);
      await tester.tap(undo);
      await flow.harness.pumpUntil(() => flow.searches.isNotEmpty);
      await flow.harness.settle();
      await flow.waitForToast();

      expect(flow.searches.length, 1);
      expect(flow.searches.single.tags, ['cat']);
    },
  );

  testWidgets(
    'importing an older export over a favorite saved for one site merges its '
    'collections instead of adding a duplicate entry for every site',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        saved: [
          const SavedSearchDraft(
            tags: ['cat'],
            siteUrl: _site,
            booruTypeName: 'danbooru',
            collections: ['pets'],
          ),
        ],
      );
      await flow.importText(
        jsonEncode({
          'version': 1,
          'data': [
            {
              'name': 'cat',
              'labels': ['animals'],
              'queryType': 'null',
            },
          ],
        }),
      );
      expect(
        find.text(appStrings(tester).favorite_tags.transfer.already_saved),
        findsOneWidget,
      );
      await flow.confirmSheet(
        find.byType(FavoriteImportSheet),
        appStrings(tester).settings.backup_and_restore.import,
      );
      await flow.waitForToast();

      expect(flow.searches.length, 1);
      expect(flow.searches.single.siteUrl, _site);
      expect(
        flow.searches.single.collections,
        unorderedEquals(['pets', 'animals']),
      );
    },
  );

  testWidgets(
    'saving a favorite query longer than 255 characters keeps the full query',
    (tester) async {
      final flow = await _FavoriteFlow.mount(tester);
      await flow.openFavoritesPage();
      await flow.driver.tapAndSettle(
        find.descendant(
          of: find.byType(FavoriteTagsPage),
          matching: find.byIcon(Symbols.add),
        ),
      );
      final longTags = [for (var i = 0; i < 30; i++) 'long_tag_name_$i'];
      expect(longTags.join(' ').length, greaterThan(255));
      await tester.enterText(_queryField, longTags.join(' '));
      await tester.pump();
      await flow.saveInPicker();
      await flow.harness.pumpUntil(() => flow.searches.isNotEmpty);
      await flow.waitForToast();

      expect(flow.searches.single.tags, longTags);
    },
  );

  testWidgets(
    'renaming a collection moves its favorites to the new name, and removing '
    'it keeps the favorites',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        favorites: {
          'cat': ['daily', 'pets'],
          'dog': ['daily'],
          'bird': [],
        },
      );
      final strings = appStrings(tester).favorite_tags;
      await flow.openFavoritesPage();
      await flow.driver.tapAndSettle(find.byTooltip(strings.manage_labels));

      await flow.driver.tapAndSettle(flow.rowMenu('daily'));
      await flow.driver.tapText(strings.labels.rename);
      await tester.enterText(find.byType(EditableText).last, 'weekly');
      await tester.pump();
      await flow.driver.tapAndSettle(find.byTooltip(strings.labels.rename));
      await flow.harness.pumpUntilFound(find.text('weekly'));

      expect(flow.collectionsOf('cat'), unorderedEquals(['weekly', 'pets']));
      expect(flow.collectionsOf('dog'), ['weekly']);

      await flow.driver.tapAndSettle(flow.rowMenu('weekly'));
      await flow.driver.tapText(strings.labels.remove_from_all);
      await flow.harness.pumpUntilFound(find.byType(KurumiDialog));
      await flow.driver.tapAndSettle(
        find.descendant(
          of: find.byType(KurumiDialog),
          matching: find.byType(FilledButton),
        ),
      );
      await flow.harness.pumpUntil(() => flow.collectionsOf('dog').isEmpty);

      expect(flow.collectionsOf('cat'), ['pets']);
      expect(
        flow.searches.map((e) => e.query),
        unorderedEquals(['cat', 'dog', 'bird']),
      );
    },
  );

  final queryFormatCases =
      <
        ({
          String format,
          QueryLanguage? language,
          List<String> saved,
          String display,
          String editorText,
          String edited,
          List<String> result,
          bool multiline,
        })
      >[
        (
          format: 'whitespace-separated',
          language: null,
          saved: ['cat', '-dog'],
          display: 'cat -dog',
          editorText: 'cat -dog',
          edited: 'cat -bird',
          result: ['cat', '-bird'],
          multiline: false,
        ),
        (
          format: 'braced-group',
          language: const GelbooruQueryLanguage(),
          saved: ['1girl', '{cat ~ dog}'],
          display: '1girl {cat ~ dog}',
          editorText: '1girl {cat ~ dog}',
          edited: '1girl {cat ~ bird}',
          result: ['1girl', '{cat ~ bird}'],
          multiline: false,
        ),
        (
          format: 'comma-separated',
          language: const ZerochanQueryLanguage(),
          saved: ['night sky', 'moon'],
          display: 'night sky, moon',
          editorText: 'night sky, moon',
          edited: 'night sky, sun',
          result: ['night sky', 'sun'],
          multiline: false,
        ),
        (
          format: 'line-per-tag',
          language: const HydrusQueryLanguage(),
          saved: ['title:a, b', '-blue eyes'],
          display: 'title:a, b, -blue eyes',
          editorText: 'title:a, b\n-blue eyes',
          edited: 'title:a, b\n-red eyes',
          result: ['title:a, b', '-red eyes'],
          multiline: true,
        ),
      ];
  for (final c in queryFormatCases) {
    testWidgets(
      'a multi-tag favorite on a ${c.format} site is listed, edited and '
      "saved in that site's own query format",
      (tester) async {
        final flow = await _FavoriteFlow.mount(
          tester,
          language: c.language,
          saved: [SavedSearchDraft(tags: c.saved, siteUrl: _site)],
        );
        await flow.openFavoritesPage();
        expect(flow.onPage(c.display), findsOneWidget);

        await flow.openEditorFor(c.display);
        expect(
          tester.widget<EditableText>(_queryField).controller.text,
          c.editorText,
        );
        if (c.multiline) {
          final field = tester.widget<QuickSearchTextField>(
            find.descendant(
              of: _picker,
              matching: find.byType(QuickSearchTextField),
            ),
          );
          expect(field.keyboardType, TextInputType.multiline);
          expect(field.textInputAction, TextInputAction.newline);
        }

        await tester.enterText(_queryField, c.edited);
        await tester.pump();
        await flow.saveInPicker();
        await flow.harness.pumpUntil(
          () => listEquals(flow.searches.single.tags, c.result),
        );
        await flow.waitForToast();

        expect(flow.searches.single.tags, c.result);
      },
    );
  }

  testWidgets(
    'a favorite saved on another site type is listed and edited in that '
    "site's query format",
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        extraLanguages: {BooruType.zerochan: const ZerochanQueryLanguage()},
        saved: [
          const SavedSearchDraft(
            tags: ['night sky', 'moon'],
            siteUrl: 'other.example',
            booruTypeName: 'zerochan',
          ),
        ],
      );
      await flow.openFavoritesPage();
      await flow.driver.tapText(
        appStrings(tester).favorite_tags.filter.this_site,
      );
      await flow.driver.tapText(
        appStrings(tester).favorite_tags.filter.all_sites,
      );
      expect(flow.onPage('night sky, moon'), findsOneWidget);

      await flow.openEditorFor('night sky, moon');
      expect(
        tester.widget<EditableText>(_queryField).controller.text,
        'night sky, moon',
      );
      await tester.enterText(_queryField, 'night sky, sun');
      await tester.pump();
      await flow.saveInPicker();
      await flow.harness.pumpUntil(
        () => listEquals(flow.searches.single.tags, ['night sky', 'sun']),
      );
      await flow.waitForToast();

      expect(flow.searches.single.tags, ['night sky', 'sun']);
      expect(flow.searches.single.booruTypeName, 'zerochan');
    },
  );

  testWidgets(
    'copying the exact value of a favorite copies it in the site query format',
    (tester) async {
      final clipboard = _mockClipboard(tester);
      final flow = await _FavoriteFlow.mount(
        tester,
        language: const ZerochanQueryLanguage(),
        saved: [
          const SavedSearchDraft(tags: ['night sky', 'moon'], siteUrl: _site),
        ],
      );
      await flow.openFavoritesPage();
      await flow.driver.tapAndSettle(flow.rowMenu('night sky, moon'));
      await flow.driver.tapText(
        appStrings(tester).favorite_tags.copy_exact_value,
      );
      await flow.waitForToast();

      expect(clipboard.text, 'night sky, moon');
    },
  );

  testWidgets(
    'saving a favorite whose query has no tags is refused and keeps the '
    'editor open',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        language: const ZerochanQueryLanguage(),
      );
      await flow.openFavoritesPage();
      await flow.driver.tapAndSettle(
        find.descendant(
          of: find.byType(FavoriteTagsPage),
          matching: find.byIcon(Symbols.add),
        ),
      );
      await tester.enterText(_queryField, ', ');
      await tester.pump();
      await flow.saveInPicker();

      expect(
        find.text(appStrings(tester).favorite_tags.editor.enter_value),
        findsOneWidget,
      );
      expect(_picker, findsOneWidget);
      expect(flow.searches, isEmpty);
    },
  );

  testWidgets(
    'a search with a spaced tag is not treated as saved when the favorite '
    'was saved as separate tags',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        tagsContainSpaces: true,
        saved: [
          const SavedSearchDraft(tags: ['samus', 'aran'], siteUrl: _site),
        ],
      );
      await flow.driver.openSearch();
      await flow.driver.addSearchTag('samus aran');
      await flow.openQueryMenu();

      expect(
        find.text(appStrings(tester).favorite_tags.save_search),
        findsOneWidget,
      );
      expect(
        find.text(appStrings(tester).favorite_tags.picker.remove),
        findsNothing,
      );
    },
  );

  testWidgets(
    'a search matches a favorite carried over from before the update that '
    'was saved as one raw query',
    (tester) async {
      final flow = await _FavoriteFlow.mount(
        tester,
        raw: {
          'a -b': ['Mine'],
        },
      );
      await flow.driver.openSearch();
      await flow.driver.addSearchTag('a');
      await flow.driver.addSearchTag('-b');
      await flow.openQueryMenu();

      expect(
        find.text(appStrings(tester).favorite_tags.picker.remove),
        findsOneWidget,
      );
      expect(
        find.text(appStrings(tester).favorite_tags.save_search),
        findsNothing,
      );
    },
  );
}

const _site = 'headless.booru.test';

final _picker = find.byType(FavoritePickerSheet);
final _queryField = find.descendant(
  of: find.descendant(of: _picker, matching: find.byType(QuickSearchTextField)),
  matching: find.byType(EditableText),
);
final _nameField = find
    .descendant(of: _picker, matching: find.byType(EditableText))
    .first;
final _createListSheet = find.byType(CreateFavoriteListSheet);

List<String> _checkedLists(WidgetTester tester) => [
  for (final tile in tester.widgetList<ListTile>(
    find.descendant(of: _picker, matching: find.byType(ListTile)),
  ))
    if (tile.leading case SizedBox(child: Checkbox(value: true)))
      (tile.title! as Text).data!,
];

final class _FavoriteFlow {
  _FavoriteFlow._(this.tester, this.harness, this.repository);

  static Future<_FavoriteFlow> mount(
    WidgetTester tester, {
    Map<String, List<String>> favorites = const {},
    Map<String, List<String>> raw = const {},
    List<SavedSearchDraft> saved = const [],
    Size? viewport,
    bool tagsContainSpaces = false,
    List<SearchOptionDefinition>? options,
    bool onSecondSite = false,
    MemoryFavoriteTagRepository? oldFavorites,
    MemorySavedSearchRepository? repository,
    MemorySearchHistoryRepository? searchHistoryRepository,
    QueryLanguage? language,
    Map<BooruType, QueryLanguage> extraLanguages = const {},
  }) async {
    final favoriteTags = oldFavorites ?? MemoryFavoriteTagRepository();
    for (final MapEntry(key: name, value: lists) in favorites.entries) {
      await favoriteTags.create(name: name, labels: lists);
    }
    for (final MapEntry(key: name, value: lists) in raw.entries) {
      await favoriteTags.create(
        name: name,
        labels: lists,
        queryType: QueryType.simple,
      );
    }
    final store = repository ?? MemorySavedSearchRepository();
    for (final draft in saved) {
      await store.add(draft);
    }
    final harness = await HeadlessAppHarness.mount(
      tester,
      booruBackend: FakeBooruBackend(
        tagsContainSpaces: tagsContainSpaces,
        searchOptions: options,
        queryLanguage: language,
        extraLanguages: extraLanguages,
      ),
      createRuntime: (backend) => backend.createRuntime(
        configs: onSecondSite ? [backend.configB] : null,
        favoriteTagRepository: favoriteTags,
        savedSearchRepository: store,
        searchHistoryRepository: searchHistoryRepository,
      ),
      viewportSize: viewport,
    );
    await harness.waitForListing(postId: onSecondSite ? 201 : 101);
    return _FavoriteFlow._(tester, harness, store);
  }

  final WidgetTester tester;
  final HeadlessAppHarness harness;
  final MemorySavedSearchRepository repository;

  AppFlowDriver get driver => harness.driver;

  List<SavedSearch> get searches => repository.searches;

  Finder get section => find.byType(FavoriteTagsSection);

  Finder inSection(String text) =>
      find.descendant(of: section, matching: find.text(text));

  Future<void> tapPill(String text) => driver.tapAndSettle(
    find.ancestor(
      of: inSection(text),
      matching: find.byType(KurumiMaterialRawChip),
    ),
  );

  Finder onPage(String text) => find.descendant(
    of: find.byType(FavoriteTagsPage),
    matching: find.text(text),
  );

  Finder rowMenu(String title) => find.descendant(
    of: find.ancestor(of: find.text(title), matching: find.byType(ListTile)),
    matching: find.byType(KurumiPopupMenuButton),
  );

  List<String> rowTitles() => [
    for (final tile in tester.widgetList<ListTile>(
      find.descendant(
        of: find.byType(FavoriteTagsPage),
        matching: find.byType(ListTile),
      ),
    ))
      (tile.title! as Text).data!,
  ];

  List<String> collectionsOf(String query) =>
      searches.singleWhere((e) => e.query == query).collections;

  List<String> selectedTags() => tester
      .widgetList<SelectedTagChip>(find.byType(SelectedTagChip))
      .map((chip) => chip.tagSearchItem.originalTag)
      .toList();

  Future<void> saveSearchAsFavorite({String? name}) async {
    await openQueryMenu();
    await driver.tapText(appStrings(tester).favorite_tags.save_search);
    await harness.pumpUntilFound(_picker);
    if (name != null) {
      await tester.enterText(_nameField, name);
      await tester.pump();
    }
    final before = searches.length;
    await saveInPicker();
    await harness.pumpUntil(() => searches.length > before);
    await waitForToast();
  }

  Future<void> chooseOption({
    required String current,
    required String next,
  }) async {
    await driver.tapAndSettle(
      find.byTooltip(appStrings(tester).search.options),
    );
    await driver.tapAndSettle(find.text(current).last);
    await driver.tapAndSettle(find.text(next).last);
    await tester.binding.handlePopRoute();
    await harness.settle();
  }

  Future<void> closeSearch() async {
    await tester.binding.handlePopRoute();
    await harness.pumpUntil(
      () => find.byType(SearchButton2).evaluate().isEmpty,
      description: 'search to close',
    );
    await harness.settle();
  }

  Future<void> runSearch(String query) async {
    final requests = harness.booruBackend;
    final before = requests.postRequestsFor(query: query).length;
    await harness.pumpUntilFound(find.byType(SearchButton2));
    await tester.tap(find.byType(SearchButton2));
    await tester.pump();
    await harness.pumpUntil(
      () => requests.postRequestsFor(query: query).length > before,
      description: 'search request for "$query"',
    );
    await harness.settle();
  }

  Future<void> importText(String text) async {
    await openFavoritesPage();
    await openPageMenu();
    await driver.tapText(appStrings(tester).settings.backup_and_restore.import);
    await tester.enterText(
      find.descendant(
        of: find.byType(FavoriteImportSheet),
        matching: find.byType(EditableText),
      ),
      text,
    );
    await harness.settle();
  }

  Future<void> openQueryMenu() => driver.tapAndSettle(
    find.descendant(
      of: find.byType(SelectedTagList),
      matching: find.byType(KurumiPopupMenuButton),
    ),
  );

  Future<void> waitForToast() async {
    await tester.pump(const Duration(seconds: 5));
    await harness.settle();
  }

  Future<void> tapInPicker(String text) => driver.tapAndSettle(
    find.descendant(of: _picker, matching: find.text(text)).last,
    ensureVisible: true,
  );

  Future<void> openEditorFor(String title) async {
    await driver.tapAndSettle(rowMenu(title));
    await driver.tapText(appStrings(tester).generic.action.edit);
    await harness.pumpUntilFound(_picker);
  }

  Future<void> saveInPicker() => driver.tapAndSettle(
    find.descendant(
      of: _picker,
      matching: find.byTooltip(appStrings(tester).generic.action.save),
    ),
  );

  Future<void> openPageMenu() => driver.tapAndSettle(
    find.descendant(
      of: find.byType(AppBar),
      matching: find.byType(KurumiPopupMenuButton),
    ),
  );

  Future<void> confirmSheet(Finder sheet, String tooltip) =>
      driver.tapAndSettle(
        find.descendant(of: sheet, matching: find.byTooltip(tooltip)),
      );

  Future<void> openFavoritesPage() async {
    await driver.tapAndSettle(find.byIcon(Symbols.menu).first);
    await tester.tap(find.byIcon(Symbols.tag).last);
    await tester.pump();
    await harness.pumpUntilFound(find.byType(FavoriteTagsPage));
    await harness.settle();
  }
}

final class _Clipboard {
  String? text;
}

_Clipboard _mockClipboard(WidgetTester tester) {
  final clipboard = _Clipboard();
  final messenger = tester.binding.defaultBinaryMessenger;
  messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
    switch (call.method) {
      case 'Clipboard.setData':
        clipboard.text = (call.arguments as Map)['text'] as String?;
      case 'Clipboard.getData':
        return {'text': clipboard.text};
    }
    return null;
  });
  addTearDown(
    () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
  );
  return clipboard;
}

class _RetryFavoriteStore implements SavedSearchRepositoryFactory {
  var attempts = 0;

  @override
  Future<SavedSearchRepository> create() async {
    if (++attempts == 1) throw const SavedSearchUnavailable('injected');
    final store = MemorySavedSearchRepository();
    await store.seed(const [
      SavedSearchDraft(tags: ['recovered']),
    ]);
    return store;
  }

  @override
  Future<void> dispose(SavedSearchRepository repository) async {}
}
