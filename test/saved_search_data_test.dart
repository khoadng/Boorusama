// Dart imports:
import 'dart:convert';
import 'dart:io';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart' as shelf;
import 'package:sqlite3/sqlite3.dart';

// Project imports:
import 'package:boorusama/core/backups/sources/providers.dart';
import 'package:boorusama/core/backups/types/backup_data_source.dart';
import 'package:boorusama/core/cache/misc_data_store.dart';
import 'package:boorusama/core/debug/data.dart';
import 'package:boorusama/core/search/histories/src/data/repo_sqlite.dart';
import 'package:boorusama/core/search/options/types.dart';
import 'package:boorusama/core/search/queries/providers.dart';
import 'package:boorusama/core/search/queries/types.dart';
import 'package:boorusama/core/search/saved/providers.dart';
import 'package:boorusama/core/search/saved/src/data/repo_sqlite.dart';
import 'package:boorusama/core/search/saved/types.dart';
import 'package:boorusama/core/search/search/src/widgets/search_controller.dart';
import 'package:boorusama/core/search/selected_tags/providers.dart';
import 'package:boorusama/core/search/selected_tags/types.dart';
import 'package:boorusama/core/tags/favorites/providers.dart';
import 'package:boorusama/core/tags/favorites/types.dart';
import 'package:boorusama/foundation/filesystem.dart';
import 'package:boorusama/foundation/info/package_info.dart';

import 'support/fakes/memory_repositories.dart';

const _local = SavedSearchDraft(
  tags: ['cat'],
  name: 'Local',
  collections: ['A'],
  siteUrl: 'site.test',
  booruTypeName: 'danbooru',
);
const _global = SavedSearchDraft(
  tags: ['cat'],
  name: 'Global',
  collections: ['B'],
  booruTypeName: 'danbooru',
);

final class _Path extends IoFileSystem {
  _Path(this.root);
  final String root;
  @override
  Future<String> getAppStoragePath() async => root;
}

final class _Store extends SavedSearchRepositorySqlite {
  _Store() : super(db: sqlite3.openInMemory()) {
    initialize();
  }
  var reads = 0;
  var rows = 0;
  @override
  Future<List<SavedSearch>> getAll() async {
    final data = await super.getAll();
    reads++;
    rows += data.length;
    return data;
  }
}

_Store _database() {
  final store = _Store();
  addTearDown(store.close);
  return store;
}

ProviderContainer _container(SavedSearchRepository store) {
  final container = ProviderContainer(
    overrides: [
      savedSearchRepoProvider.overrideWith((_) => store),
      queryLanguageByNameProvider.overrideWith(
        (_, name) => const DefaultQueryLanguage(),
      ),
    ],
  );
  addTearDown(container.dispose);
  return container;
}

SavedSearchesNotifier _actions(SavedSearchRepository store) =>
    _container(store).read(savedSearchesProvider.notifier);

Future<SavedSearchesNotifier> _addBoth(_Store store) async {
  final actions = _actions(store);
  await actions.addOrMerge(_local);
  await actions.addOrMerge(_global);
  expect(await store.getAll(), hasLength(2));
  return actions;
}

void main() {
  test(
    'the backup handler preserves both scopes and refuses unavailable storage',
    () async {
      final scratch = Directory.systemTemp.createTempSync(
        'favorites-transfer-',
      );
      addTearDown(() => scratch.deleteSync(recursive: true));
      BackupCapabilities handler(SavedSearchRepository? store) {
        final container = ProviderContainer(
          overrides: [
            appVersionProvider.overrideWithValue(null),
            appFileSystemProvider.overrideWithValue(_Path(scratch.path)),
            savedSearchRepoProvider.overrideWith((_) {
              if (store == null) throw const SavedSearchUnavailable('injected');
              return store;
            }),
          ],
        );
        addTearDown(container.dispose);
        return container.read(favoriteTagsBackupSourceProvider).capabilities;
      }

      Future<String> exportData(BackupCapabilities handler) async {
        final response = await handler.server.export(
          shelf.Request('GET', Uri.parse('https://example.test/favorite_tags')),
        );
        return response.readAsString();
      }

      final source = _database();
      await _addBoth(source);
      final file = File('${scratch.path}/favorites.json')
        ..writeAsStringSync(await exportData(handler(source)));
      final missing = handler(null);
      await expectLater(
        exportData(missing),
        throwsA(isA<SavedSearchUnavailable>()),
      );
      final failed = await missing.file!.prepareImport(file.path, null);
      await expectLater(
        failed.executeImport(),
        throwsA(isA<SavedSearchUnavailable>()),
      );

      final target = _database();
      final valid = handler(target);
      final empty = FavoriteImport.parse(await exportData(valid));
      expect(empty, isA<FavoriteImportFull>());
      expect(empty.drafts, isEmpty);
      for (var pass = 0; pass < 2; pass++) {
        final ready = await valid.file!.prepareImport(file.path, null);
        await ready.executeImport();
        expect(await target.getAll(), unorderedEquals(await source.getAll()));
      }
    },
  );

  test(
    'An unavailable store fails a save instead of acknowledging it',
    () async {
      final scratch = Directory.systemTemp.createTempSync('unavailable-store-');
      addTearDown(() => scratch.deleteSync(recursive: true));
      final blocker = File('${scratch.path}/file')..createSync();
      final factory = SqliteSavedSearchRepositoryFactory(
        fileSystem: _Path(blocker.path),
        logger: AppLogger(),
      );
      Future<void> save() async {
        final repo = await factory.create();
        addTearDown(() => factory.dispose(repo));
        await _actions(repo).saveDraft(_local);
      }

      await expectLater(save(), throwsA(isA<Exception>()));
    },
  );
  for (final version in [2, 3]) {
    for (final reverse in [false, true]) {
      test(
        'v$version preserves both scopes and dates on repeat import (reverse=$reverse)',
        () async {
          final source = _database();
          await _addBoth(source);
          final original = await source.getAll();
          final records = encodeFavoritePayload(original);
          if (version == 2) {
            for (final row in records) {
              row
                ..remove('id')
                ..remove('scope');
            }
          }
          final text = jsonEncode({
            'version': version,
            'data': reverse ? records.reversed.toList() : records,
          });
          final drafts = FavoriteImport.parse(text).drafts;
          expect(drafts, hasLength(2));
          final target = _database();
          final actions = _actions(target);
          expect(await actions.importDrafts(drafts), 2);
          final saved = await target.getAll();
          expect(
            [
              for (final s in saved)
                (s.name, s.siteUrl, s.collections.join(',')),
            ],
            unorderedEquals([('Local', 'site.test', 'A'), ('Global', '', 'B')]),
          );
          if (version == 3) expect(saved, unorderedEquals(original));
          expect(await actions.importDrafts(drafts.reversed.toList()), 0);
          expect(await target.getAll(), saved);
        },
      );
    }
  }

  test(
    'two independently named or typed records retain their own ID and metadata',
    () async {
      final store = _database();
      final actions = _actions(store);
      final when = DateTime.utc(2025);
      final drafts = [
        for (final (id, name, typed, engine) in const [
          ('first', 'Local', false, 'danbooru'),
          ('second', 'Local', false, 'danbooru'),
          ('third', 'Local', true, 'danbooru'),
          ('fourth', 'Local', false, 'hydrus'),
          ('fifth', 'Renamed', false, 'danbooru'),
        ])
          SavedSearchDraft(
            id: id,
            name: name,
            tags: const ['blue eyes'],
            typed: typed,
            options: const SearchOptionValues({'sort': '5'}),
            siteUrl: 'site.test',
            booruTypeName: engine,
            collections: [id],
            createdAt: when,
            updatedAt: when.add(const Duration(hours: 1)),
          ),
      ];
      final original = drafts.map(SavedSearch.fromDraft).toList();
      final data = encodeFavorites(
        original,
        format: FavoriteExportFormat.everything,
      );
      final parsed = FavoriteImport.parse(data).drafts;
      expect(await actions.importDrafts(parsed), original.length);
      expect(await actions.importDrafts(parsed.reversed.toList()), 0);
      expect(
        encodeFavoritePayload(await store.getAll()),
        unorderedEquals(encodeFavoritePayload(original)),
      );
    },
  );

  test(
    'a conflict copy cannot be mistaken for an unrelated identical query',
    () async {
      final store = _database();
      final actions = _actions(store);
      final original = _local.copyWith(id: () => 'original');
      final unrelated = _local.copyWith(
        id: () => 'unrelated',
        name: () => 'Other',
        collections: ['C'],
      );
      await actions.importDrafts([original, unrelated]);
      final incoming = original.copyWith(
        name: () => 'Other',
        collections: ['B'],
      );
      expect(await actions.importDrafts([incoming]), 1);
      final saved = await store.getAll();
      expect(saved, hasLength(3));
      expect(saved.singleWhere((e) => e.id == 'unrelated').collections, ['C']);
      expect(await actions.importDrafts([unrelated, incoming]), 0);
      expect(await actions.importDrafts([incoming, unrelated]), 0);
      expect(await store.getAll(), saved);
    },
  );

  test('independent edits of one backed up favorite keep both versions exactly once', () async {
    final store = _database();
    final actions = _actions(store);
    final local = _local.copyWith(id: () => 'same');
    final other = local.copyWith(
      name: () => 'Other device',
      collections: ['different'],
    );
    await actions.importDrafts([local]);
    expect(await actions.importWithReport([other]), (
      inserted: 1,
      updated: 0,
      unchanged: 0,
      conflicts: 1,
    ));
    expect(await actions.importWithReport([other]), (
      inserted: 0,
      updated: 0,
      unchanged: 1,
      conflicts: 0,
    ));
    final rows = await store.getAll();
    expect(rows.map((e) => e.id).toSet(), hasLength(2));
    expect(rows.singleWhere((e) => e.id == 'same').collections, ['A']);
    expect(rows.singleWhere((e) => e.name == 'Other device').collections, [
      'different',
    ]);
  });

  test('malformed structured favorites fail as a whole instead of becoming plain or global', () {
    final row = encodeFavoritePayload([SavedSearch.fromDraft(_local)]).single;
    String payload(List<Object> rows, {Object version = 3}) =>
        jsonEncode({'version': version, 'data': rows});
    final valid = {...row, 'id': 'valid'};
    for (final data in [
      '{"version":3,"data":[',
      '[{}',
      payload([row], version: 4),
      payload([row], version: '3'),
      payload([row, row]),
      payload([row], version: 1),
      payload([row], version: 2),
      payload([
        {...row, 'siteUrl': 34}
          ..remove('scope')
          ..remove('id'),
      ], version: 2),
      for (final patch in [
        {'scope': 'new-kind'},
        {'scope': 'everywhere'},
        {'siteUrl': ''},
        {'siteUrl': 'site.test/?token=secret'},
        {'siteUrl': false},
        {'id': ''},
        {'id': '__seeded__'},
        {'typed': 42},
        {'options': '{"files":42}'},
        {'options': '['},
        {'updatedAt': null},
        {'createdAt': 'invalid'},
        {
          'tags': ['cat', ''],
        },
        {
          'tags': ['cat', 3],
        },
        {'tags': []},
        {
          'collections': ['A', null],
        },
      ])
        payload([
          valid,
          {...row, ...patch},
        ]),
    ]) {
      expect(
        FavoriteImport.parse(data),
        isA<FavoriteImportInvalid>(),
        reason: data,
      );
    }
    expect(FavoriteImport.parse('cat dog'), isA<FavoriteImportPlain>());
  });

  test(
    'malformed persisted fields block export instead of widening the query',
    () async {
      final store = _database();
      await store.add(_local);
      final row = (await store.getAll()).single.toMap();
      for (final key in [
        'id',
        'tags',
        'site_url',
        'booru_type_name',
        'options',
        'typed',
        'collections',
        'created_at',
      ]) {
        expect(
          () => SavedSearch.fromMap({...row, key: null}),
          throwsFormatException,
          reason: key,
        );
      }
      store.db.execute("UPDATE saved_searches SET options = '[bad'");
      await expectLater(store.getAll(), throwsFormatException);
    },
  );

  test(
    'Renaming a global favorite leaves the local favorite unchanged',
    () async {
      final store = _database();
      final actions = await _addBoth(store);
      final entries = await store.getAll();
      final local = entries.singleWhere((s) => !s.isEverywhere);
      final global = entries.singleWhere((s) => s.isEverywhere);
      await actions.save(global.copyWith(name: () => 'Renamed'));
      expect(await store.getAll(), contains(local));
    },
  );
  test(
    'An old single tag matches its replay and stays distinct from two tags',
    () async {
      final store = _database();
      await store.seed([
        SavedSearchDraft.fromFavorite(
          FavoriteTag(
            name: 'blue eyes',
            createdAt: DateTime.utc(2024),
            updatedAt: null,
            labels: null,
          ),
        ),
      ]);
      final search = (await store.getAll()).single;
      final tags = SelectedTagController();
      final page = SearchPageController(
        tagsController: tags,
        textMatchers: null,
      );
      addTearDown(tags.dispose);
      addTearDown(page.dispose);
      page.tapFavorite(search.tags, search.options, typed: search.typed);
      expect(tags.rawTags, ['blue_eyes']);
      expect(
        (
          search.hasSearch(tags.rawTags, search.options),
          search.hasSearch(['blue', 'eyes'], search.options),
        ),
        (true, false),
      );
    },
  );
  test('A second write failure rolls back the entire import', () async {
    final store = _database();
    final container = _container(store);
    store.db.execute("""
       CREATE TRIGGER deny_write BEFORE INSERT ON saved_searches
       WHEN NEW.name = 'fail' BEGIN SELECT RAISE(ABORT, 'injected'); END;
    """);
    final actions = container.read(savedSearchesProvider.notifier);
    await expectLater(
      actions.importDrafts(const [
        _local,
        SavedSearchDraft(tags: ['dog'], name: 'fail'),
      ]),
      throwsA(isA<SqliteException>()),
    );
    final stored = await store.getAll();
    final visible = await container.read(savedSearchesProvider.future);
    expect((stored.length, visible.length), (0, 0));
  });
  test(
    'an edit or delete from a stale tab cannot erase a later change',
    () async {
      final store = _database();
      final container = _container(store);
      final actions = container.read(savedSearchesProvider.notifier);
      await actions.addOrMerge(_local);
      final old = (await store.getAll()).single;
      await store.update(old.copyWith(collections: ['A', 'new']));
      await expectLater(
        actions.save(old.copyWith(name: () => 'Stale'), original: old),
        throwsA(isA<SavedSearchChanged>()),
      );
      await expectLater(
        actions.remove(old),
        throwsA(isA<SavedSearchChanged>()),
      );
      final current = (await store.getAll()).single;
      expect(current.collections, ['A', 'new']);
      expect(current.name, 'Local');
      expect(await container.read(savedSearchesProvider.future), [current]);
    },
  );

  test('overlapping picker additions keep both sets of collections', () async {
    final store = _database();
    final container = _container(store);
    final actions = container.read(savedSearchesProvider.notifier);
    await Future.wait([
      actions.saveDraft(_local),
      actions.saveDraft(_local.copyWith(collections: ['B'])),
    ]);
    final saved = await store.getAll();
    expect(saved.single.collections, ['A', 'B']);
    expect(await container.read(savedSearchesProvider.future), saved);
  });

  test('Overlapping saves of the same search produce one favorite', () async {
    final store = _database();
    final actions = _actions(store);
    await Future.wait([actions.addOrMerge(_local), actions.addOrMerge(_local)]);
    expect((await store.getAll()).length, 1);
  });
  test('An interrupted history migration can reopen without losing its existing row', () async {
    final db = sqlite3.openInMemory();
    addTearDown(db.close);
    db.execute("""
      CREATE TABLE search_history (
        id INTEGER PRIMARY KEY, query TEXT NOT NULL, type TEXT NOT NULL,
        booru_type_name TEXT NOT NULL, site_url TEXT NOT NULL,
        created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
        search_count INTEGER DEFAULT 1, UNIQUE(query,type)
      );
      INSERT INTO search_history VALUES (1,'cat','simple','danbooru','site.test',1,2,3);
      CREATE TABLE migrations_history (
        version INTEGER PRIMARY KEY, applied_at INTEGER NOT NULL,
        success INTEGER NOT NULL, error_message TEXT
      );
      CREATE TRIGGER deny_log BEFORE INSERT ON migrations_history
        WHEN NEW.success=1 BEGIN SELECT RAISE(ABORT, 'injected'); END;
    """);
    final store = SearchHistoryRepositorySqlite(db: db);
    expect(
      store.initialize,
      throwsA(
        isA<SqliteException>().having(
          (e) => e.message,
          'original failure',
          contains('injected'),
        ),
      ),
    );
    expect(db.userVersion, 0);
    expect(db.autocommit, isTrue);
    expect(
      db.select('PRAGMA table_info(search_history)').map((r) => r['name']),
      isNot(contains('options')),
    );
    db.execute('DROP TRIGGER deny_log');
    store.initialize();
    expect((await store.getHistories()).single.searchCount, 3);
  });
  for (final fromLegacy in [false, true]) {
    test(
      'a missing destination requires an explicit recovery choice (legacy=$fromLegacy)',
      () async {
        final markers = MemoryMiscDataStore();
        final hive = MemoryFavoriteTagRepository();
        await hive.create(name: 'old', labels: ['original']);
        ProviderContainer open(_Store store) {
          final container = ProviderContainer(
            overrides: [
              miscDataStoreProvider.overrideWithValue(markers),
              favoriteTagRepositoryFactoryProvider.overrideWithValue(
                MemoryFavoriteTagRepositoryFactory(hive),
              ),
              savedSearchRepositoryFactoryProvider.overrideWithValue(
                MemorySavedSearchRepositoryFactory(store),
              ),
            ],
          );
          addTearDown(container.dispose);
          return container;
        }

        final initial = _database();
        final first = open(initial);
        final migrated = await first.read(savedSearchesProvider.future);
        expect(migrated.single.collections, ['original']);
        await first
            .read(savedSearchesProvider.notifier)
            .remove(migrated.single);
        expect(await open(initial).read(savedSearchesProvider.future), isEmpty);
        expect(hive.tags.single.name, 'old');

        final replacement = _database();
        final missing = open(replacement);
        await expectLater(
          missing.read(savedSearchesProvider.future),
          throwsA(isA<SavedSearchRecoveryRequired>()),
        );
        await expectLater(
          missing.read(savedSearchRepoProvider.future),
          throwsA(isA<SavedSearchRecoveryRequired>()),
        );
        expect(await replacement.isSeeded(), isFalse);
        expect(await replacement.getAll(), isEmpty);
        await missing
            .read(savedSearchesProvider.notifier)
            .recover(fromLegacy: fromLegacy);
        final result = await missing.read(savedSearchesProvider.future);
        expect(result.map((s) => s.query), fromLegacy ? ['old'] : isEmpty);
        expect(await replacement.isSeeded(), isTrue);
        expect(
          await open(replacement).read(savedSearchesProvider.future),
          result,
        );
      },
    );
  }

  test(
    'a missing membership aborts migration before the marker is set',
    () async {
      final store = _database();
      store.db.execute('''
      CREATE TRIGGER ignore_membership BEFORE INSERT ON saved_search_collections
      BEGIN SELECT RAISE(IGNORE); END;
    ''');
      await expectLater(
        store.seed(const [_local]),
        throwsA(isA<SavedSearchUnavailable>()),
      );
      expect(await store.isSeeded(), isFalse);
      expect(await store.getAll(), isEmpty);
      store.db.execute('DROP TRIGGER ignore_membership');
      await store.seed(const [_local]);
      expect((await store.getAll()).single.collections, ['A']);
    },
  );

  test(
    'an invalid Hive entry leaves all rows and the seed marker uncommitted',
    () async {
      final store = _database();
      await expectLater(
        store.seed(const [
          _local,
          SavedSearchDraft(tags: ['']),
        ]),
        throwsFormatException,
      );
      expect(await store.isSeeded(), isFalse);
      expect(await store.getAll(), isEmpty);
      await store.seed(const [_local, _global]);
      expect(await store.isSeeded(), isTrue);
      expect(await store.getAll(), hasLength(2));
    },
  );

  test('pre-ID favorites keep their dates, row keys, memberships and a stable identity', () async {
    final db = sqlite3.openInMemory();
    addTearDown(db.close);
    db.execute('''
      CREATE TABLE saved_searches (
        id INTEGER PRIMARY KEY AUTOINCREMENT, name TEXT, tags TEXT NOT NULL,
        options TEXT NOT NULL DEFAULT '', site_url TEXT NOT NULL DEFAULT '',
        booru_type_name TEXT NOT NULL DEFAULT '', typed INTEGER NOT NULL DEFAULT 0,
        created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL
      );
      CREATE TABLE saved_search_collections (
        saved_search_id INTEGER NOT NULL, name TEXT NOT NULL,
        PRIMARY KEY (saved_search_id, name)
      );
      INSERT INTO saved_searches VALUES
        (42,'Legacy','["blue eyes"]','','old.test','danbooru',1,1,2);
      INSERT INTO saved_search_collections VALUES(42,'keep');
    ''');
    final store = SavedSearchRepositorySqlite(db: db)..initialize();
    final row = (await store.getAll()).single;
    expect(row.id, isNot('42'));
    expect(row.typed, isTrue);
    expect(row.collections, ['keep']);
    expect(row.createdAt.millisecondsSinceEpoch, 1);
    expect(row.updatedAt.millisecondsSinceEpoch, 2);
    store.initialize();
    expect((await store.getAll()).single, row);
    await store.update(row.copyWith(name: () => 'Renamed'));
    expect(db.select('SELECT id FROM saved_searches').single['id'], 42);
    expect((await store.getAll()).single.id, row.id);
    expect((await store.getAll()).single.collections, ['keep']);
  });

  for (final valid in [true, false]) {
    test(
      'v1 history with missing migration log repairs only verified schemas (valid=$valid)',
      () async {
        final db = sqlite3.openInMemory();
        addTearDown(db.close);
        db.execute('''
        CREATE TABLE search_history (
          id INTEGER PRIMARY KEY, query TEXT NOT NULL, type TEXT NOT NULL,
          booru_type_name TEXT NOT NULL, site_url TEXT NOT NULL,
          created_at INTEGER NOT NULL, updated_at INTEGER NOT NULL,
          search_count INTEGER DEFAULT 1, options TEXT NOT NULL DEFAULT '',
          UNIQUE(query,type,${valid ? 'options' : 'site_url'})
        );
        CREATE INDEX idx_search_history_updated_at ON search_history(updated_at);
        INSERT INTO search_history VALUES
          (14,'cat','simple','hydrus','site.test',1,2,9,'{"sort":"5"}');
        PRAGMA user_version = 1;
      ''');
        final store = SearchHistoryRepositorySqlite(db: db);
        if (!valid) {
          expect(store.initialize, throwsException);
          expect(db.userVersion, 1);
          expect(db.select('SELECT * FROM search_history').single['id'], 14);
          return;
        }
        store.initialize();
        expect(db.userVersion, 2);
        final original = (await store.getHistories()).single;
        expect(original.searchCount, 9);
        expect(original.options.get('sort'), '5');
        expect(original.createdAt.millisecondsSinceEpoch, 1);
        for (final (site, engine, sort) in const [
          ('other.test', 'hydrus', '5'),
          ('site.test', 'hydrus', '8'),
          ('site.test', 'danbooru', '5'),
        ]) {
          await store.addHistory(
            'cat',
            queryType: QueryType.simple,
            siteUrl: site,
            booruTypeName: engine,
            options: SearchOptionValues({'sort': sort}),
          );
        }
        expect(await store.getHistories(), hasLength(4));
        await store.removeHistory(original);
        final remaining = await store.getHistories();
        expect(remaining, hasLength(3));
        expect(remaining, isNot(contains(original)));
        store.initialize();
        expect(await store.getHistories(), remaining);
      },
    );
  }

  test('Importing distinct favorites avoids reading the full collection for each insert', () async {
    final store = _database();
    final container = _container(store);
    final actions = container.read(savedSearchesProvider.notifier);
    await container.read(savedSearchesProvider.future);
    store
      ..rows = 0
      ..reads = 0;
    const count = 1024;
    final drafts = [
      for (var i = 0; i < count; i++)
        SavedSearchDraft(
          tags: ['tag_$i'],
          booruTypeName: 'danbooru',
          siteUrl: 'site.test',
          collections: const ['A'],
        ),
    ];
    final timer = Stopwatch()..start();
    final imported = await actions.importDrafts(drafts);
    timer.stop();
    expect(imported, count);
    expect(
      store.rows,
      lessThanOrEqualTo(count * 4),
      reason:
          '${store.reads} full reads, ${store.rows} materialized rows, ${timer.elapsedMilliseconds} ms.',
    );
  }, timeout: const Timeout(Duration(minutes: 2)));
}
