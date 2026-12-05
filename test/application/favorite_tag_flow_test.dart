// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart';

// Project imports:
import 'package:boorusama/core/search/search/src/widgets/search_app_bar.dart';
import 'package:boorusama/core/search/search/src/widgets/selected_tag_chip.dart';
import 'package:boorusama/core/tags/favorites/src/pages/edit_favorite_tag_sheet.dart';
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

      final valueField = find.descendant(
        of: find.byType(EditFavoriteTagSheet),
        matching: find.byType(EditableText),
      );
      expect(valueField, findsOneWidget);
      await tester.enterText(valueField, 'cat');
      expect(tester.widget<EditableText>(valueField).controller.text, 'cat');
      await tester.pump();
      final saveButton = find.descendant(
        of: find.byType(EditFavoriteTagSheet),
        matching: find.byTooltip('Save'),
      );
      expect(saveButton, findsOneWidget);
      await tester.ensureVisible(saveButton);
      await tester.tap(saveButton);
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

      expect(find.text('cat'), findsNothing);
    },
  );

  testWidgets(
    'a label typed but not added is still saved with the favorite',
    (tester) async {
      final flow = await _FavoriteFlow.mount(tester);
      await flow.openFavoritesPage();
      await tester.tap(
        find.descendant(
          of: find.byType(FavoriteTagsPage),
          matching: find.byIcon(Symbols.add),
        ),
      );
      await tester.pump();
      await flow.harness.settle(tester);

      final fields = find.descendant(
        of: find.byType(EditFavoriteTagSheet),
        matching: find.byType(EditableText),
      );
      await tester.enterText(fields.first, 'cat');
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(EditFavoriteTagSheet),
          matching: find.byType(KurumiSwitchListTile),
        ),
      );
      await flow.harness.settle(tester);
      await tester.enterText(fields.last, 'animals');
      await tester.pump();
      await tester.tap(
        find.descendant(
          of: find.byType(EditFavoriteTagSheet),
          matching: find.byTooltip('Save'),
        ),
      );
      await flow.harness.pumpUntil(
        tester,
        () => flow.repository.tags.isNotEmpty,
      );

      expect(flow.repository.tags.single.labels, ['animals']);
    },
  );

  final labelCases = [
    (labels: ['animals'], shown: true, user: 'already uses labels'),
    (labels: <String>[], shown: false, user: 'has no labels'),
  ];
  for (final c in labelCases) {
    testWidgets(
      'the new favorite sheet ${c.shown ? 'opens' : 'hides'} labels when '
      'the user ${c.user}',
      (tester) async {
        final flow = await _FavoriteFlow.mount(
          tester,
          existingLabels: c.labels,
        );
        await flow.openFavoritesPage();
        await tester.tap(
          find.descendant(
            of: find.byType(FavoriteTagsPage),
            matching: find.byIcon(Symbols.add),
          ),
        );
        await tester.pump();
        await flow.harness.settle(tester);

        expect(
          find.descendant(
            of: find.byType(EditFavoriteTagSheet),
            matching: find.byTooltip(
              appStrings(tester).favorite_tags.editor.add_label,
            ),
          ),
          c.shown ? findsOneWidget : findsNothing,
        );
      },
    );

    testWidgets(
      'search ${c.shown ? 'shows' : 'hides'} the favorite label filter when '
      'the user ${c.user}',
      (tester) async {
        final flow = await _FavoriteFlow.mount(
          tester,
          existingLabels: c.labels,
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

  final operatorCases = ['-dog', '~dog'];
  for (final tag in operatorCases) {
    testWidgets(
      'favoriting the selected search tag $tag saves it as typed',
      (tester) async {
        final flow = await _FavoriteFlow.mount(tester);
        await flow.driver.openSearch();
        await tester.enterText(
          find.descendant(
            of: find.byType(SearchAppBar),
            matching: find.byType(EditableText),
          ),
          tag,
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await flow.harness.settle(tester);

        await tester.longPress(find.byType(SelectedTagChip));
        await tester.pump();
        await flow.harness.pumpUntilFound(
          tester,
          find.byType(KurumiContextMenuTile),
        );
        await tester.tap(
          find.text(appStrings(tester).post.detail.add_to_favorites),
        );
        await flow.harness.pumpUntil(
          tester,
          () => flow.repository.tags.isNotEmpty,
        );

        expect(flow.repository.tags.single.name, tag);
      },
    );
  }
}

final class _FavoriteFlow {
  _FavoriteFlow._(this.tester, this.harness, this.repository)
    : driver = AppFlowDriver(tester: tester, harness: harness);

  static Future<_FavoriteFlow> mount(
    WidgetTester tester, {
    List<String>? existingLabels,
  }) async {
    final backend = FakeBooruBackend();
    final repository = MemoryFavoriteTagRepository();
    if (existingLabels != null) {
      await repository.create(name: 'cat', labels: existingLabels);
    }
    final harness = await HeadlessAppHarness.mount(
      tester,
      booruBackend: backend,
      runtime: backend.createRuntime(favoriteTagRepository: repository),
    );
    await harness.pumpUntilFound(tester, postTile(101));
    await harness.settle(tester);
    return _FavoriteFlow._(tester, harness, repository);
  }

  final WidgetTester tester;
  final HeadlessAppHarness harness;
  final MemoryFavoriteTagRepository repository;
  final AppFlowDriver driver;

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
