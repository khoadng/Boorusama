// Flutter imports:
import 'package:flutter/services.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

// Project imports:
import 'package:boorusama/core/search/search/src/widgets/search_app_bar.dart';
import 'package:boorusama/core/search/search/src/widgets/selected_tag_chip.dart';
import 'package:boorusama/core/search/search/src/widgets/selected_tag_list.dart';
import 'package:boorusama/core/search/selected_tags/types.dart';
import 'package:boorusama/core/tags/favorites/src/pages/create_favorite_list_sheet.dart';
import 'package:boorusama/core/tags/favorites/src/pages/favorite_picker_sheet.dart';
import 'package:boorusama/core/tags/favorites/src/pages/favorite_transfer_sheets.dart';
import 'package:boorusama/core/tags/favorites/widgets.dart';

import '../support/boorusama_test_runtime.dart';
import 'support/app_flow_driver.dart';
import 'support/app_flow_finders.dart';
import 'support/fake_booru_backend.dart';
import 'support/headless_app_harness.dart';

void main() {
  testWidgets(
    'creates and removes a favorite tag through the UI',
    (tester) async {
      final backend = FakeBooruBackend();
      final repository = MemoryFavoriteTagRepository();
      final harness = HeadlessAppHarness(
        booruBackend: backend,
        runtime: backend.createRuntime(
          favoriteTagRepository: repository,
        ),
      );
      addTearDown(() => harness.teardown(tester));

      await harness.pump(tester);
      await tester.tap(find.byIcon(Symbols.menu).first);
      await tester.pump();
      await harness.settle(tester);
      await tester.tap(find.byIcon(Symbols.tag).last);
      await tester.pump();
      await harness.pumpUntilFound(tester, find.byType(FavoriteTagsPage));
      await harness.settle(tester);

      await tester.tap(
        find.descendant(
          of: find.byType(FavoriteTagsPage),
          matching: find.byIcon(Symbols.add),
        ),
      );
      await tester.pump();
      await harness.settle(tester);

      await tester.enterText(
        find.descendant(of: _picker, matching: find.byType(EditableText)),
        'cat',
      );
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: _picker,
          matching: find.byTooltip(appStrings(tester).generic.action.save),
        ),
      );
      await harness.pumpUntil(
        tester,
        () => repository.tags.isNotEmpty,
      );
      await harness.settle(tester);

      expect(repository.tags.single.name, 'cat');
      expect(find.text('cat'), findsOneWidget);
      final row = find.byWidgetPredicate(
        (widget) => widget.runtimeType.toString() == '_ListTile',
      );
      expect(row, findsOneWidget);
      await tester.tap(
        find.descendant(
          of: row,
          matching: find.byType(KurumiPopupMenuButton),
        ),
      );
      await harness.settle(tester);
      expect(find.byType(KurumiPopupMenuItem), findsNWidgets(3));
      await tester.tap(find.byType(KurumiPopupMenuItem).last);
      await harness.pumpUntil(
        tester,
        () => repository.tags.isEmpty,
      );
      await harness.settle(tester);
      await tester.pump(const Duration(seconds: 5));
      await harness.settle(tester);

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
        await flow.harness.pumpUntilFound(tester, find.text('cat'));

        expect(
          find.byType(FavoriteTagLabelSelectorField),
          c.shown ? findsOneWidget : findsNothing,
        );
      },
    );
  }

  testWidgets(
    'saving a multi-tag search to a new list from the query menu keeps it as '
    'one raw query',
    (tester) async {
      final flow = await _FavoriteFlow.mount(tester);
      await flow.driver.openSearch();
      await flow.addSearchTag('cat');
      await flow.addSearchTag('-dog');

      await flow.openQueryMenu();
      await flow.tapText(appStrings(tester).post.detail.add_to_favorites);
      await flow.harness.pumpUntilFound(tester, _picker);
      await flow.tapInPicker(appStrings(tester).favorite_tags.picker.new_list);
      await flow.harness.pumpUntilFound(tester, _createListSheet);
      await tester.enterText(
        find.descendant(
          of: _createListSheet,
          matching: find.byType(EditableText),
        ),
        'animals',
      );
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: _createListSheet,
          matching: find.byTooltip(appStrings(tester).generic.action.ok),
        ),
      );
      await tester.pump();
      await flow.harness.settle(tester);
      expect(_checkedLists(tester), ['animals']);
      await flow.saveInPicker();
      await flow.harness.pumpUntil(
        tester,
        () => flow.repository.tags.isNotEmpty,
      );

      await flow.waitForToast();

      final saved = flow.repository.tags.single;
      expect(saved.name, 'cat -dog');
      expect(saved.queryType, QueryType.simple);
      expect(saved.labels, ['animals']);
    },
  );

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
      await flow.addSearchTag('dog');

      await flow.openQueryMenu();
      await flow.tapText(appStrings(tester).post.detail.add_to_favorites);
      await flow.harness.pumpUntilFound(tester, _picker);
      for (final list in c.checked) {
        await flow.tapInPicker(list);
      }
      expect(_picker, findsOneWidget);
      await flow.saveInPicker();
      await flow.harness.pumpUntil(
        tester,
        () => flow.repository.tags.length == 2,
      );
      await flow.waitForToast();

      expect(
        flow.repository.tags.firstWhere((e) => e.name == 'dog').labels ??
            const <String>[],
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
      await flow.addSearchTag('dog');

      await flow.openQueryMenu();
      await flow.tapText(appStrings(tester).post.detail.add_to_favorites);
      await flow.harness.pumpUntilFound(tester, _picker);
      await flow.tapInPicker('artists');
      await tester.tap(
        find.descendant(
          of: _picker,
          matching: find.byTooltip(appStrings(tester).generic.action.cancel),
        ),
      );
      await tester.pump();
      await flow.harness.settle(tester);

      expect(_picker, findsOneWidget);
      await flow.tapText(appStrings(tester).booru.unsaved_changes_discard);

      expect(_picker, findsNothing);
      expect(flow.repository.tags.map((e) => e.name), ['cat']);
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
      await flow.addSearchTag('dog');
      await flow.openQueryMenu();
      await flow.tapText(appStrings(tester).post.detail.add_to_favorites);
      await flow.harness.pumpUntilFound(tester, _picker);

      final last = find.descendant(
        of: _picker,
        matching: find.text('collection_0'),
      );
      await tester.scrollUntilVisible(
        last,
        200,
        scrollable: find
            .descendant(of: _picker, matching: find.byType(Scrollable))
            .last,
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
      await flow.tapText(appStrings(tester).favorite_tags.filter.no_group);
      await flow.tapText(appStrings(tester).favorite_tags.filter.by_label);
      expect(find.text('cat'), findsOneWidget);

      await flow.tapText('ANIMALS');
      expect(find.text('cat'), findsNothing);
      expect(find.text('blue_archive'), findsOneWidget);

      await tester.pageBack();
      await flow.harness.settle(tester);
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
        await flow.addSearchTag('cat');

        await flow.openQueryMenu();
        await flow.tapText(appStrings(tester).favorite_tags.picker.remove);
        await flow.harness.pumpUntilFound(tester, find.byType(KurumiDialog));
        await flow.tapText(
          c.confirm
              ? appStrings(tester).favorite_tags.picker.remove
              : appStrings(tester).generic.action.cancel,
        );
        if (c.confirm) {
          await flow.harness.pumpUntil(
            tester,
            () => flow.repository.tags.isEmpty,
          );
          await flow.waitForToast();
        }

        expect(flow.repository.tags.map((e) => e.name), c.kept);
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
      await tester.tap(
        find.descendant(
          of: find.ancestor(
            of: find.text('cat'),
            matching: find.byType(ListTile),
          ),
          matching: find.byType(KurumiPopupMenuButton),
        ),
      );
      await flow.harness.settle(tester);
      await flow.tapText(appStrings(tester).generic.action.edit);
      await flow.harness.pumpUntilFound(tester, _picker);
      expect(_checkedLists(tester), ['daily']);

      await tester.enterText(
        find.descendant(of: _picker, matching: find.byType(EditableText)).first,
        'cat_ears',
      );
      await tester.pump();
      await flow.saveInPicker();
      await flow.harness.pumpUntil(
        tester,
        () => flow.repository.tags.single.name == 'cat_ears',
      );
      await flow.waitForToast();

      expect(flow.repository.tags.single.labels, ['daily']);
    },
  );

  final operatorCases = ['-dog', '~dog'];
  for (final tag in operatorCases) {
    testWidgets(
      'favoriting the selected search tag $tag saves it as typed',
      (tester) async {
        final flow = await _FavoriteFlow.mount(tester);
        await flow.driver.openSearch();
        await flow.addSearchTag(tag);

        await tester.longPress(find.byType(SelectedTagChip));
        await tester.pump();
        await flow.harness.pumpUntilFound(
          tester,
          find.byType(KurumiContextMenuTile),
        );
        await flow.tapText(appStrings(tester).post.detail.add_to_favorites);
        await flow.harness.pumpUntilFound(tester, _picker);
        await flow.saveInPicker();
        await flow.harness.pumpUntil(
          tester,
          () => flow.repository.tags.isNotEmpty,
        );
        await flow.waitForToast();

        expect(flow.repository.tags.single.name, tag);
      },
    );
  }

  testWidgets(
    'exporting everything and importing it on another device keeps raw '
    'queries and collections',
    (tester) async {
      final clipboard = _mockClipboard(tester);
      final source = await _FavoriteFlow.mount(
        tester,
        favorites: {
          'cat': ['animals'],
        },
        raw: {
          'rating:general order:score': ['daily'],
        },
      );
      await source.openFavoritesPage();
      await source.openPageMenu();
      await source.tapText(
        appStrings(tester).settings.backup_and_restore.export,
      );
      await source.confirmSheet(
        find.byType(FavoriteExportSheet),
        appStrings(tester).post.action.copy,
      );
      await source.waitForToast();
      await source.harness.teardown(tester);

      final target = await _FavoriteFlow.mount(
        tester,
        favorites: {
          'cat': ['pets'],
        },
      );
      await target.openFavoritesPage();
      await target.openPageMenu();
      await target.tapText(
        appStrings(tester).settings.backup_and_restore.import,
      );
      await tester.enterText(
        find.descendant(
          of: find.byType(FavoriteImportSheet),
          matching: find.byType(EditableText),
        ),
        clipboard.text!,
      );
      await target.harness.settle(tester);
      expect(
        find.text(appStrings(tester).favorite_tags.transfer.already_saved),
        findsOneWidget,
      );
      await target.confirmSheet(
        find.byType(FavoriteImportSheet),
        appStrings(tester).settings.backup_and_restore.import,
      );
      await target.waitForToast();

      final saved = {for (final t in target.repository.tags) t.name: t};
      expect(saved['cat']?.labels, unorderedEquals(['pets', 'animals']));
      expect(saved['rating:general order:score']?.labels, ['daily']);
      expect(
        saved['rating:general order:score']?.queryType,
        QueryType.simple,
      );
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
      await flow.tapText(appStrings(tester).settings.backup_and_restore.import);
      final sheet = find.byType(FavoriteImportSheet);
      expect(
        find.ancestor(of: sheet, matching: find.byType(Dialog)),
        findsNothing,
      );
      await tester.enterText(
        find.descendant(of: sheet, matching: find.byType(EditableText)),
        [for (var i = 0; i < 40; i++) 'tag_$i'].join(' '),
      );
      await flow.harness.settle(tester);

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
      await flow.openFavoritesPage();
      await flow.openPageMenu();
      await flow.tapText(appStrings(tester).settings.backup_and_restore.import);
      await tester.enterText(
        find.descendant(
          of: find.byType(FavoriteImportSheet),
          matching: find.byType(EditableText),
        ),
        'cat  dog cat',
      );
      await flow.harness.settle(tester);
      await flow.confirmSheet(
        find.byType(FavoriteImportSheet),
        appStrings(tester).settings.backup_and_restore.import,
      );
      await flow.waitForToast();

      expect(
        flow.repository.tags.map((t) => t.name),
        unorderedEquals(['cat', 'dog']),
      );
    },
  );
}

final _picker = find.byType(FavoritePickerSheet);
final _createListSheet = find.byType(CreateFavoriteListSheet);

List<String> _checkedLists(WidgetTester tester) => [
  for (final tile in tester.widgetList<ListTile>(
    find.descendant(of: _picker, matching: find.byType(ListTile)),
  ))
    if (tile.leading case SizedBox(child: Checkbox(value: true)))
      (tile.title! as Text).data!,
];

final class _FavoriteFlow {
  _FavoriteFlow._(this.tester, this.harness, this.repository)
    : driver = AppFlowDriver(tester: tester, harness: harness);

  static Future<_FavoriteFlow> mount(
    WidgetTester tester, {
    Map<String, List<String>> favorites = const {},
    Map<String, List<String>> raw = const {},
    Size? viewport,
  }) async {
    final backend = FakeBooruBackend();
    final repository = MemoryFavoriteTagRepository();
    for (final MapEntry(key: name, value: lists) in favorites.entries) {
      await repository.create(name: name, labels: lists);
    }
    for (final MapEntry(key: name, value: lists) in raw.entries) {
      await repository.create(
        name: name,
        labels: lists,
        queryType: QueryType.simple,
      );
    }
    final harness = await HeadlessAppHarness.mount(
      tester,
      booruBackend: backend,
      runtime: backend.createRuntime(favoriteTagRepository: repository),
      viewportSize: viewport,
    );
    await harness.pumpUntilFound(tester, postTile(101));
    await harness.settle(tester);
    return _FavoriteFlow._(tester, harness, repository);
  }

  final WidgetTester tester;
  final HeadlessAppHarness harness;
  final MemoryFavoriteTagRepository repository;
  final AppFlowDriver driver;

  Future<void> addSearchTag(String tag) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(SearchAppBar),
        matching: find.byType(EditableText),
      ),
      tag,
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await harness.settle(tester);
  }

  Future<void> openQueryMenu() async {
    await tester.tap(
      find.descendant(
        of: find.byType(SelectedTagList),
        matching: find.byType(KurumiPopupMenuButton),
      ),
    );
    await harness.settle(tester);
  }

  Future<void> tapText(String text) async {
    await tester.tap(find.text(text).last);
    await tester.pump();
    await harness.settle(tester);
  }

  Future<void> waitForToast() async {
    await tester.pump(const Duration(seconds: 5));
    await harness.settle(tester);
  }

  Future<void> tapInPicker(String text) async {
    final target = find.descendant(of: _picker, matching: find.text(text));
    await tester.ensureVisible(target.last);
    await tester.pump();
    await tester.tap(target.last);
    await tester.pump();
    await harness.settle(tester);
  }

  Future<void> saveInPicker() async {
    await tester.tap(
      find.descendant(
        of: _picker,
        matching: find.byTooltip(appStrings(tester).generic.action.save),
      ),
    );
    await tester.pump();
    await harness.settle(tester);
  }

  Future<void> openPageMenu() async {
    await tester.tap(
      find.descendant(
        of: find.byType(AppBar),
        matching: find.byType(KurumiPopupMenuButton),
      ),
    );
    await harness.settle(tester);
  }

  Future<void> confirmSheet(Finder sheet, String tooltip) async {
    await tester.tap(
      find.descendant(of: sheet, matching: find.byTooltip(tooltip)),
    );
    await tester.pump();
    await harness.settle(tester);
  }

  Future<void> openFavoritesPage() async {
    await tester.tap(find.byIcon(Symbols.menu).first);
    await tester.pump();
    await harness.settle(tester);
    await tester.tap(find.byIcon(Symbols.tag).last);
    await tester.pump();
    await harness.pumpUntilFound(tester, find.byType(FavoriteTagsPage));
    await harness.settle(tester);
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
