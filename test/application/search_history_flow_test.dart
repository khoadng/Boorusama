// Flutter imports:
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:material_symbols_icons/symbols.dart';
import 'package:material_ui/material_ui.dart' show ListTile;
import 'package:sqlite3/sqlite3.dart';

// Project imports:
import 'package:boorusama/boorus/gelbooru/tags/query_language.dart';
import 'package:boorusama/boorus/gelbooru_v2/tags/query_language.dart';
import 'package:boorusama/boorus/hydrus/tags/query_language.dart';
import 'package:boorusama/boorus/philomena/tags/query_language.dart';
import 'package:boorusama/boorus/zerochan/tags/query_language.dart';
import 'package:boorusama/core/cache/misc_data_store.dart';
import 'package:boorusama/core/search/histories/src/data/repo_sqlite.dart';
import 'package:boorusama/core/search/landing/landing.dart';
import 'package:boorusama/core/search/histories/src/widgets/full_history_view.dart';
import 'package:boorusama/core/search/histories/src/widgets/search_history_section.dart';
import 'package:boorusama/core/search/search/src/widgets/desktop_search_bar.dart';
import 'package:boorusama/core/search/search/src/widgets/add_tag_button.dart';
import 'package:boorusama/core/search/options/types.dart';
import 'package:boorusama/core/search/queries/types.dart';
import 'package:boorusama/core/search/search/src/widgets/favorite_tags_section.dart';
import 'package:boorusama/core/search/search/src/widgets/search_app_bar.dart';
import 'package:boorusama/core/search/search/src/widgets/search_button.dart';
import 'package:boorusama/core/search/search/src/widgets/selected_tag_chip.dart';
import 'package:boorusama/core/search/suggestions/tag_suggestion_items.dart';

import '../support/fakes/memory_repositories.dart';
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
  final typedCases = <(String, QueryLanguage, String, List<String>)>[
    (
      'braced group',
      const GelbooruQueryLanguage(),
      '{cat ~ dog}',
      ['{cat ~ dog}'],
    ),
    (
      'tag beside a braced group',
      const GelbooruQueryLanguage(),
      '1girl {cat ~ dog}',
      ['1girl', '{cat ~ dog}'],
    ),
    (
      'parenthesized or group',
      const GelbooruV2QueryLanguage(),
      '( cat ~ dog )',
      ['( cat ~ dog )'],
    ),
    (
      'tag with parentheses',
      const GelbooruV2QueryLanguage(),
      'saber (fate)',
      ['saber_(fate)'],
    ),
    (
      'comma separated tags with parentheses support',
      const PhilomenaQueryLanguage(),
      'night sky, hu tao',
      ['night sky', 'hu tao'],
    ),
    (
      'expression with parentheses',
      const PhilomenaQueryLanguage(),
      'safe, (pony OR horse)',
      ['safe', '(pony OR horse)'],
    ),
    (
      'plain comma separated tags',
      const ZerochanQueryLanguage(),
      'night sky, hu tao',
      ['night sky', 'hu tao'],
    ),
    ('leading dash', const ZerochanQueryLanguage(), '-tag', ['-tag']),
    (
      'line with commas',
      const HydrusQueryLanguage(),
      'title:komi-san wa, komyushou desu',
      ['title:komi-san wa, komyushou desu'],
    ),
  ];
  for (final (name, language, typed, expected) in typedCases) {
    testWidgets('typing a $name "$typed" adds $expected', (tester) async {
      final app = await _SearchHistoryApp.mount(tester, language: language);

      await app.openSearch();
      await app.addTag(typed);

      expect(app.selectedTags(), expected);
    });
  }

  testWidgets('a negated tag keeps its bang and shows it on the chip', (
    tester,
  ) async {
    final app = await _SearchHistoryApp.mount(
      tester,
      language: const PhilomenaQueryLanguage(),
    );

    await app.openSearch();
    await app.addTag('!safe');

    expect(app.selectedTags(), ['!safe']);
    expect(find.textContaining('!', findRichText: true), findsWidgets);
    expect(find.textContaining('safe', findRichText: true), findsWidgets);
  });

  testWidgets('a namespaced tag keeps its underscores on the chip', (
    tester,
  ) async {
    final app = await _SearchHistoryApp.mount(
      tester,
      language: const HydrusQueryLanguage(),
    );

    await app.openSearch();
    await app.addTag('artist:foo_bar');

    expect(app.selectedTags(), ['artist:foo_bar']);
    expect(find.textContaining('artist:', findRichText: true), findsWidgets);
    expect(find.textContaining('foo_bar', findRichText: true), findsWidgets);
  });

  testWidgets(
    'a search run with a changed option is remembered apart from the same '
    'tags without it, and comes back from history with that option',
    (tester) async {
      final db = _openHistoryDb();
      final first = await _SearchHistoryApp.mount(
        tester,
        db: db,
        options: [_order],
      );

      await first.search(['cat']);
      await first.openSearch();
      await first.chooseOption(current: 'Newest', next: 'Oldest');
      await first.addTag('cat');
      await first.runSearch();
      await first.harness.teardown();

      final second = await _SearchHistoryApp.mount(
        tester,
        db: db,
        options: [_order],
      );
      await second.openSearch();
      expect(second.history(), ['cat Order: Oldest', 'cat']);

      await second.tapHistory('cat Order: Oldest');
      await second.runSearch();

      expect(
        second.harness.booruBackend
            .postRequestsFor(query: 'cat')
            .last
            .searchOptions
            ?.get('order'),
        'oldest',
      );
    },
  );

  testWidgets(
    'history saved before options were remembered still loads and is reused '
    'when searched again',
    (tester) async {
      final db = _openHistoryDb()
        ..execute('''
          CREATE TABLE search_history (
            id INTEGER PRIMARY KEY,
            query TEXT NOT NULL,
            type TEXT NOT NULL,
            booru_type_name TEXT NOT NULL,
            site_url TEXT NOT NULL,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            search_count INTEGER DEFAULT 1,
            UNIQUE(query, type)
          );
        ''')
        ..execute(
          'INSERT INTO search_history '
          '(query, type, booru_type_name, site_url, created_at, updated_at) '
          "VALUES ('[\"cat\"]', 'list', 'danbooru', 'example.com', 1, 1)",
        );
      final app = await _SearchHistoryApp.mount(tester, db: db);

      await app.search(['cat']);
      await app.openSearch();

      expect(app.history(), ['cat']);
    },
  );

  testWidgets(
    'searching again from history restores the tag, repeats the request, '
    'and keeps a single entry at the top',
    (tester) async {
      final app = await _SearchHistoryApp.mount(tester);

      await app.search(['cat']);
      await app.search(['dog']);
      await app.openSearch();
      expect(app.history(), ['dog', 'cat']);

      await app.tapHistory('cat');
      expect(app.selectedTags(), ['cat']);

      await app.runSearch();
      expect(app.postQueries.where((q) => q == 'cat'), hasLength(2));

      await app.goHome();
      await app.openSearch();
      expect(app.history(), ['cat', 'dog']);
    },
  );

  testWidgets(
    'a multi-tag search is remembered as one entry that restores every tag '
    'in order',
    (tester) async {
      final app = await _SearchHistoryApp.mount(tester);

      await app.search(['cat', 'blue_hair']);
      await app.openSearch();
      expect(app.history(), ['cat blue_hair']);

      await app.tapHistory('cat blue_hair');
      expect(app.selectedTags(), ['cat', 'blue_hair']);
    },
  );

  testWidgets(
    'a raw query is remembered as typed and comes back as one unlabelled '
    'chip',
    (tester) async {
      final app = await _SearchHistoryApp.mount(tester);

      await app.openSearch();
      await app.addRawQuery('cat -dog');
      await app.runSearch();
      await app.goHome();
      await app.openSearch();
      expect(app.history(), ['cat -dog']);

      await app.tapHistory('cat -dog');
      expect(app.selectedTags(), ['cat -dog']);
      expect(find.textContaining('RAW', findRichText: true), findsNothing);
    },
  );

  final typedSpaceCases = [
    (tagsContainSpaces: false, searched: 'genshin_impact'),
    (tagsContainSpaces: true, searched: 'genshin impact'),
  ];
  for (final c in typedSpaceCases) {
    testWidgets(
      'typing "genshin impact" searches ${c.searched} when the site '
      '${c.tagsContainSpaces ? 'has' : 'does not have'} spaces in its tags',
      (tester) async {
        final app = await _SearchHistoryApp.mount(
          tester,
          tagsContainSpaces: c.tagsContainSpaces,
        );

        await app.search(['genshin impact']);
        await app.openSearch();

        expect(app.harness.booruBackend.postRequests.last.tags, [c.searched]);
        expect(app.history(), [c.searched]);
      },
    );
  }

  testWidgets(
    'editing a tag and typing a space keeps it one tag on a site without '
    'spaces in its tags',
    (tester) async {
      final app = await _SearchHistoryApp.mount(tester);
      await app.openSearch();
      await app.addTag('genshin');

      await tester.tap(find.byType(SelectedTagChip));
      await app.harness.settle();
      await tester.enterText(find.byType(EditableText).last, 'genshin impact');
      await tester.pump(const Duration(milliseconds: 400));
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await app.harness.settle();

      expect(app.selectedTags(), ['genshin_impact']);
    },
  );

  testWidgets(
    'opening a tag with a space for editing and confirming leaves it unchanged',
    (tester) async {
      final app = await _SearchHistoryApp.mount(
        tester,
        tagsContainSpaces: true,
      );
      await app.openSearch();
      await app.addTag('samus aran');

      await tester.tap(find.byType(SelectedTagChip));
      await app.harness.settle();
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await app.harness.settle();

      expect(app.selectedTags(), ['samus aran']);
    },
  );

  final autocompleteCases =
      <(String, QueryLanguage?, bool, String, String, List<String>)>[
        (
          'a site with spaces in its tags',
          null,
          true,
          'samus a',
          'samus aran',
          ['samus aran'],
        ),
        (
          'a comma separated site',
          const PhilomenaQueryLanguage(),
          false,
          'night sky, hu',
          'hu tao',
          ['night sky', 'hu tao'],
        ),
        (
          'a site with a negation prefix',
          const PhilomenaQueryLanguage(),
          false,
          '!sa',
          'safe',
          ['!safe'],
        ),
      ];
  for (final (name, language, spaces, typed, suggested, expected)
      in autocompleteCases) {
    testWidgets('typing "$typed" on $name suggests "$suggested" and picking it '
        'adds $expected', (tester) async {
      final app = await _SearchHistoryApp.mount(
        tester,
        language: language,
        tagsContainSpaces: spaces,
        suggestions: const ['samus aran', 'hu tao', 'safe'],
      );

      await app.openSearch();
      await app.typeSearch(typed);
      await app.pickSuggestion(suggested);

      expect(app.selectedTags(), expected);
    });
  }

  testWidgets(
    'editing a tag on a site with spaces in its tags completes the typed '
    'words from a suggestion',
    (tester) async {
      final app = await _SearchHistoryApp.mount(
        tester,
        tagsContainSpaces: true,
        suggestions: const ['samus aran'],
      );
      await app.openSearch();
      await app.addTag('samus');

      await tester.tap(find.byType(SelectedTagChip));
      await app.harness.settle();
      await tester.enterText(find.byType(EditableText).last, 'samus a');
      await tester.pump(const Duration(milliseconds: 400));
      await app.pickSuggestion('samus aran');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await app.harness.settle();

      expect(app.selectedTags(), ['samus aran']);
    },
  );

  testWidgets(
    'a search mixing a tag and a raw query comes back from history as the '
    'same two chips',
    (tester) async {
      final app = await _SearchHistoryApp.mount(tester);

      await app.openSearch();
      await app.addTag('cat');
      await app.addRawQuery('( dog ~ fox )');
      await app.runSearch();
      await app.goHome();
      await app.openSearch();
      await app.tapHistory('cat ( dog ~ fox )');

      expect(app.selectedTags(), ['cat', '( dog ~ fox )']);
    },
  );

  final rawQueryConfirms = [
    (
      name: 'clicking OK',
      confirm: (WidgetTester tester) => tester.tap(
        find.text(appStrings(tester).generic.action.ok).last,
        kind: PointerDeviceKind.mouse,
      ),
    ),
    (
      name: 'pressing Enter on OK',
      confirm: (WidgetTester tester) async {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      },
    ),
  ];
  for (final c in rawQueryConfirms) {
    testWidgets(
      'on desktop, ${c.name} adds a raw query typed from the search bar',
      (tester) async {
        final app = await _SearchHistoryApp.mount(
          tester,
          viewport: kDesktopViewport,
        );
        await app.harness.pumpUntilFound(find.byType(DesktopSearchbar));
        await tester.tap(
          find.descendant(
            of: find.byType(DesktopSearchbar),
            matching: find.byType(EditableText),
          ),
        );
        await app.harness.settle();

        await app.tapText(appStrings(tester).search.raw_query);
        await tester.enterText(find.byType(EditableText).last, 'cat -dog');
        await c.confirm(tester);
        await app.harness.settle();

        expect(app.selectedTags(), ['cat -dog']);
      },
    );
  }

  testWidgets(
    'tapping history while tags are selected adds its tags to the selection',
    (tester) async {
      final app = await _SearchHistoryApp.mount(tester);

      await app.search(['cat']);
      await app.openSearch();
      await app.addTag('dog');
      await app.tapHistory('cat');

      expect(app.selectedTags(), ['dog', 'cat']);
    },
  );

  testWidgets(
    'the search page lists the five newest searches while the full history '
    'keeps them all',
    (tester) async {
      final app = await _SearchHistoryApp.mount(tester);
      const tags = ['a1', 'a2', 'a3', 'a4', 'a5', 'a6'];

      for (final tag in tags) {
        await app.search([tag]);
      }
      await app.openSearch();
      expect(app.history(), ['a6', 'a5', 'a4', 'a3', 'a2']);

      await app.openFullHistory();
      expect(app.fullHistory(), tags.reversed);
    },
  );

  testWidgets(
    'typing in the full history narrows the list and reopening it shows '
    'everything again',
    (tester) async {
      final app = await _SearchHistoryApp.mount(tester);
      for (final tag in ['cat', 'dog', 'cat_ears']) {
        await app.search([tag]);
      }
      await app.openSearch();
      await app.openFullHistory();

      await app.filterFullHistory('cat');
      expect(app.fullHistory(), ['cat_ears', 'cat']);

      await app.closeFullHistory();
      await app.openFullHistory();
      expect(app.fullHistory(), ['cat_ears', 'dog', 'cat']);
    },
  );

  testWidgets(
    'tapping an entry in the full history returns to search with its tags',
    (tester) async {
      final app = await _SearchHistoryApp.mount(tester);
      await app.search(['cat', 'blue_hair']);
      await app.openSearch();
      await app.openFullHistory();

      await app.tapFullHistory('cat blue_hair');

      expect(find.byType(FullHistoryView), findsNothing);
      expect(app.selectedTags(), ['cat', 'blue_hair']);
    },
  );

  testWidgets(
    'removing an entry from the full history removes it from the search page',
    (tester) async {
      final app = await _SearchHistoryApp.mount(tester);
      for (final tag in ['cat', 'dog']) {
        await app.search([tag]);
      }
      await app.openSearch();
      await app.openFullHistory();

      await app.removeFromFullHistory('cat');
      expect(app.fullHistory(), ['dog']);

      await app.closeFullHistory();
      expect(app.history(), ['dog']);
    },
  );

  testWidgets(
    'clearing history asks first, and only confirming empties it',
    (tester) async {
      final app = await _SearchHistoryApp.mount(tester);
      await app.search(['cat']);
      await app.openSearch();
      await app.openFullHistory();
      final strings = appStrings(tester);

      await app.tapText(strings.search.history.clear);
      await app.tapText(strings.generic.action.cancel);
      expect(app.fullHistory(), ['cat']);

      await app.tapText(strings.search.history.clear);
      await app.tapText(strings.generic.action.ok);
      expect(app.fullHistory(), isEmpty);

      await app.closeFullHistory();
      expect(find.byType(SearchHistorySection), findsOneWidget);
      expect(
        find.text(strings.search.history.history.toUpperCase()),
        findsNothing,
      );
    },
  );

  testWidgets('search history is still there after restarting the app', (
    tester,
  ) async {
    final db = _openHistoryDb();
    final first = await _SearchHistoryApp.mount(tester, db: db);
    await first.search(['cat', 'blue_hair']);
    await first.harness.teardown();

    final second = await _SearchHistoryApp.mount(tester, db: db);
    await second.openSearch();

    expect(second.history(), ['cat blue_hair']);
  });

  testWidgets(
    'folded landing sections hide their content and stay folded after '
    'restarting the app',
    (tester) async {
      final db = _openHistoryDb();
      final misc = MemoryMiscDataStore();
      final first = await _SearchHistoryApp.mount(tester, db: db, misc: misc);
      await first.search(['cat']);
      await first.openSearch();

      await first.toggleSection(LandingSection.history);
      await first.toggleSection(LandingSection.favorites);
      expect(first.history(), isEmpty);
      expect(find.byType(ImportTagButton), findsNothing);
      await first.harness.teardown();

      final second = await _SearchHistoryApp.mount(
        tester,
        db: db,
        misc: misc,
      );
      await second.openSearch();
      expect(second.history(), isEmpty);
      expect(find.byType(ImportTagButton), findsNothing);

      await second.toggleSection(LandingSection.history);
      expect(second.history(), ['cat']);
    },
  );

  testWidgets('see all opens the full history while history is folded', (
    tester,
  ) async {
    final app = await _SearchHistoryApp.mount(tester);
    await app.search(['cat']);
    await app.openSearch();
    await app.toggleSection(LandingSection.history);

    await app.openFullHistory();

    expect(app.fullHistory(), ['cat']);
  });

  testWidgets('editing folded metatags unfolds them first', (tester) async {
    final app = await _SearchHistoryApp.mount(
      tester,
      viewport: kDesktopViewport,
    );
    await app.openDesktopSuggestions();
    await app.toggleSection(LandingSection.metatags);
    expect(find.byType(AddTagButton), findsNothing);

    await app.tapIcon(Symbols.edit);

    expect(find.byType(AddTagButton), findsOneWidget);
  });
}

Database _openHistoryDb() {
  final db = sqlite3.openInMemory();
  addTearDown(db.close);
  return db;
}

/// Drives search history through the real SQLite store, which orders entries
/// by last use and merges repeats, unlike the in-memory fake.
final class _SearchHistoryApp {
  _SearchHistoryApp._(this.tester, this.harness);

  static Future<_SearchHistoryApp> mount(
    WidgetTester tester, {
    Database? db,
    MiscDataStore? misc,
    Size viewport = kMobileViewport,
    bool tagsContainSpaces = false,
    List<SearchOptionDefinition>? options,
    QueryLanguage? language,
    List<String> suggestions = const [],
  }) async {
    final harness = await HeadlessAppHarness.mount(
      tester,
      booruBackend: FakeBooruBackend(
        tagsContainSpaces: tagsContainSpaces,
        searchOptions: options,
        queryLanguage: language,
      )..autocompleteTags.addAll(suggestions),
      createRuntime: (backend) => backend.createRuntime(
        searchHistoryRepository: SearchHistoryRepositorySqlite(
          db: db ?? _openHistoryDb(),
        )..initialize(),
        miscDataStore: misc,
      ),
      viewportSize: viewport,
    );
    await harness.waitForListing(postId: 101);
    return _SearchHistoryApp._(tester, harness);
  }

  final WidgetTester tester;
  final HeadlessAppHarness harness;

  List<String> get postQueries => harness.booruBackend.postQueries;

  /// Searches [tags] from the home screen and returns home.
  Future<void> search(List<String> tags) async {
    await openSearch();
    for (final tag in tags) {
      await addTag(tag);
    }
    await runSearch();
    await goHome();
  }

  Future<void> openSearch() async {
    await harness.driver.openSearch();
    await harness.pumpUntilFound(find.byType(SearchHistorySection));
  }

  Future<void> goHome() async {
    await tester.binding.handlePopRoute();
    await harness.pumpUntil(
      () => find.byType(SearchAppBar).evaluate().isEmpty,
      description: 'search to close',
    );
    await harness.settle();
  }

  Future<void> addTag(String tag) => harness.driver.addSearchTag(tag);

  Future<void> typeSearch(String text) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(SearchAppBar),
        matching: find.byType(EditableText),
      ),
      text,
    );
    await tester.pump(const Duration(milliseconds: 400));
  }

  Finder suggestion(String tag) => find.descendant(
    of: find.byType(TagSuggestionItems),
    matching: find.text(tag),
  );

  Future<void> pickSuggestion(String tag) async {
    await harness.pumpUntilFound(suggestion(tag));
    await harness.driver.tapAndSettle(suggestion(tag));
  }

  Future<void> addRawQuery(String query) async {
    await tapText(appStrings(tester).search.raw_query);
    await tester.enterText(find.byType(EditableText).last, query);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await harness.settle();
  }

  Future<void> chooseOption({
    required String current,
    required String next,
  }) async {
    await harness.driver.tapAndSettle(
      find.byTooltip(appStrings(tester).search.options),
    );
    await harness.driver.tapAndSettle(find.text(current).last);
    await harness.driver.tapAndSettle(find.text(next).last);
    await tester.binding.handlePopRoute();
    await harness.settle();
  }

  Future<void> runSearch() async {
    final query = selectedTags().join(' ');
    final before = postQueries.where((q) => q == query).length;
    // History is ordered by a millisecond timestamp, so keep searches from
    // landing on the same one.
    await tester.runAsync(() => Future<void>.delayed(_timestampGap));
    await harness.pumpUntilFound(find.byType(SearchButton2));
    await tester.tap(find.byType(SearchButton2));
    await tester.pump();
    await harness.pumpUntil(
      () => postQueries.where((q) => q == query).length > before,
      description: 'search request for "$query"',
    );
    await harness.settle();
  }

  Future<void> openDesktopSuggestions() async {
    await harness.pumpUntilFound(find.byType(DesktopSearchbar));
    await tester.tap(
      find.descendant(
        of: find.byType(DesktopSearchbar),
        matching: find.byType(EditableText),
      ),
    );
    await harness.settle();
  }

  Future<void> toggleSection(LandingSection section) =>
      harness.driver.tapAndSettle(
        find.byWidgetPredicate(
          (widget) =>
              widget is LandingSectionTitle && widget.section == section,
        ),
        ensureVisible: true,
      );

  Future<void> tapIcon(IconData icon) =>
      harness.driver.tapAndSettle(find.byIcon(icon).first);

  Future<void> tapText(String text) => harness.driver.tapText(text);

  List<String> selectedTags() => tester
      .widgetList<SelectedTagChip>(find.byType(SelectedTagChip))
      .map((chip) => chip.tagSearchItem.originalTag)
      .toList();

  /// History entries on the search page, newest first.
  List<String> history() => _labels(find.byType(SearchHistorySection));

  Future<void> tapHistory(String label) => harness.driver.tapAndSettle(
    _entry(find.byType(SearchHistorySection), label),
    ensureVisible: true,
  );

  Future<void> openFullHistory() async {
    await tester.tap(find.text(appStrings(tester).generic.action.view_all));
    await harness.pumpUntilFound(find.byType(FullHistoryView));
    await harness.settle();
  }

  Future<void> closeFullHistory() async {
    await tester.binding.handlePopRoute();
    await harness.pumpUntil(
      () => find.byType(FullHistoryView).evaluate().isEmpty,
      description: 'full history to close',
    );
    await harness.settle();
  }

  List<String> fullHistory() => _labels(find.byType(FullHistoryView));

  Future<void> filterFullHistory(String text) async {
    await tester.enterText(
      find.descendant(
        of: find.byType(FullHistoryView),
        matching: find.byType(EditableText),
      ),
      text,
    );
    await harness.settle();
  }

  Future<void> tapFullHistory(String label) =>
      harness.driver.tapAndSettle(_entry(find.byType(FullHistoryView), label));

  Future<void> removeFromFullHistory(String label) =>
      harness.driver.tapAndSettle(
        find.descendant(
          of: _entry(find.byType(FullHistoryView), label),
          matching: find.byIcon(Symbols.close),
        ),
      );

  Finder _entries(Finder list) =>
      find.descendant(of: list, matching: find.byType(ListTile));

  Finder _entry(Finder list, String label) {
    final entries = _entries(list);
    final count = entries.evaluate().length;
    return [
      for (var i = 0; i < count; i++) entries.at(i),
    ].singleWhere((entry) => _label(entry) == label);
  }

  List<String> _labels(Finder list) {
    final entries = _entries(list);
    final count = entries.evaluate().length;
    return [for (var i = 0; i < count; i++) _label(entries.at(i))];
  }

  /// The query an entry shows, with its tags joined by spaces.
  String _label(Finder entry) => tester
      .widgetList<Text>(
        find.descendant(
          of: find.descendant(
            of: entry,
            matching: find.byType(SearchHistoryQueryWidget),
          ),
          matching: find.byType(Text),
        ),
      )
      .map((text) => text.data)
      .join(' ');
}

const _timestampGap = Duration(milliseconds: 2);
