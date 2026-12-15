// Run with flutter test --platform chrome test/web/search_storage.dart.
@TestOn('browser')
library;

// Dart imports:
import 'dart:async';
import 'dart:js_interop';

// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:web/web.dart' as web;

// Project imports:
import 'package:boorusama/core/search/histories/src/data/repo_web.dart';
import 'package:boorusama/core/search/options/types.dart';
import 'package:boorusama/core/search/saved/src/data/repo_web.dart';
import 'package:boorusama/core/search/saved/types.dart';
import 'package:boorusama/core/search/selected_tags/types.dart';
import 'package:boorusama/foundation/database/indexed_db_store.dart';

void main() {
  test(
    'Seeding, updating and deleting favorites works in a fresh browser',
    () async {
      final store = SavedSearchRepositoryIndexedDb();
      await store.initialize();
      addTearDown(store.close);
      expect(await store.isSeeded(), isFalse);
      await expectLater(
        store.seed(const [
          SavedSearchDraft(tags: ['first']),
          SavedSearchDraft(tags: []),
        ]),
        throwsFormatException,
      );
      expect(await store.isSeeded(), isFalse);
      expect(await store.getAll(), isEmpty);
      await store.seed([
        const SavedSearchDraft(tags: ['first'], collections: ['A']),
      ]);
      expect(await store.isSeeded(), isTrue);
      final saved = (await store.add(
        const SavedSearchDraft(tags: ['second']),
      ))!;
      await store.update(saved.copyWith(name: () => 'named'));
      expect(
        (await store.getAll()).singleWhere((s) => s.id == saved.id).name,
        'named',
      );
      await store.remove(saved.id);
      expect((await store.getAll()).single.collections, ['A']);
    },
  );

  test('two connections performing simultaneous restores keep one copy and both memberships', () async {
    final first = SavedSearchRepositoryIndexedDb();
    final second = SavedSearchRepositoryIndexedDb();
    await first.initialize();
    await second.initialize();
    addTearDown(first.close);
    addTearDown(second.close);
    Future<void> restore(SavedSearchRepository store, String collection) async {
      await store.write(
        (batch) => SavedSearchImportIndex(batch.rows).apply(batch, [
          SavedSearchDraft(
            id: 'shared-id',
            tags: const ['shared'],
            siteUrl: 'site.test',
            booruTypeName: 'hydrus',
            collections: [collection],
            options: const SearchOptionValues({'sort': '5'}),
          ),
        ]),
      );
    }

    await Future.wait([restore(first, 'A'), restore(second, 'B')]);
    final rows = await first.getAll();
    expect(
      rows.singleWhere((s) => s.id == 'shared-id').collections,
      unorderedEquals(['A', 'B']),
    );
    expect(await second.getAll(), rows);
  });

  test('a failed IndexedDB request aborts every queued write', () async {
    final store = IndexedDbStore(dbName: 'rollback', storeName: 'items');
    await store.initialize(
      indexes: const [
        IndexConfig(name: 'id', keyPath: ['id'], unique: true),
      ],
    );
    addTearDown(store.close);
    await expectLater(
      store.write<void>((tx) {
        tx.add({'id': 'same'});
        tx.add({'id': 'same'});
      }),
      throwsException,
    );
    expect(await store.getAll(), isEmpty);
  });

  test(
    'an old tab blocking a schema upgrade reports a retryable error',
    () async {
      final request = web.window.indexedDB.open('blocked-upgrade', 1);
      final opened = Completer<web.IDBDatabase>();
      request.onsuccess = (web.Event e) {
        opened.complete(request.result! as web.IDBDatabase);
      }.toJS;
      final old = await opened.future;
      IndexedDbStore create() => IndexedDbStore(
        dbName: 'blocked-upgrade',
        storeName: 'items',
        version: 2,
      );
      try {
        await expectLater(create().initialize(), throwsException);
      } finally {
        old.close();
      }
      final retry = create();
      await retry.initialize();
      addTearDown(retry.close);
      expect(await retry.getAll(), isEmpty);
    },
  );

  test(
    'upgrading existing browser history keeps dates, counts and old options',
    () async {
      final old = IndexedDbStore(
        dbName: kSearchHistoryDbName,
        storeName: 'search_history',
      );
      await old.initialize(
        indexes: const [
          IndexConfig(
            name: 'query_type',
            keyPath: ['query', 'type'],
            unique: true,
          ),
          IndexConfig(name: 'updated_at', keyPath: ['updated_at']),
        ],
      );
      await old.write<void>((tx) {
        for (final query in ['cat', 'dog']) {
          tx.add({
            'query': query,
            'type': 'simple',
            'booru_type_name': 'hydrus',
            'site_url': 'a.test',
            'created_at': 10,
            'updated_at': 20,
            'search_count': 7,
            if (query == 'dog') 'options': '{"sort":"5"}',
          });
        }
      });
      old.close();
      final store = SearchHistoryRepositoryIndexedDb();
      await store.initialize();
      addTearDown(store.close);
      final histories = await store.getHistories();
      expect(histories, hasLength(2));
      final cat = histories.singleWhere((h) => h.query == 'cat');
      expect(cat.options.isEmpty, isTrue);
      expect(cat.createdAt.millisecondsSinceEpoch, 10);
      expect(cat.updatedAt.millisecondsSinceEpoch, 20);
      expect(
        histories.singleWhere((h) => h.query == 'dog').options.get('sort'),
        '5',
      );
      await Future.wait([
        for (final site in ['a.test', 'b.test', 'a.test'])
          store.addHistory(
            'cat',
            queryType: QueryType.simple,
            booruTypeName: 'hydrus',
            siteUrl: site,
          ),
      ]);
      final updated = await store.getHistories();
      expect(updated, hasLength(3));
      expect(
        updated
            .singleWhere((h) => h.query == 'cat' && h.siteUrl == 'a.test')
            .searchCount,
        9,
      );
      await store.clearAll();
    },
  );

  test('Removing one history variant preserves the other sort order in the browser', () async {
    final store = SearchHistoryRepositoryIndexedDb();
    await store.initialize();
    addTearDown(store.close);
    Future<void> save(String sort) async {
      await store.addHistory(
        '["night"]',
        queryType: QueryType.list,
        booruTypeName: 'hydrus',
        siteUrl: 'a.test',
        options: SearchOptionValues({'sort': sort}),
      );
    }

    await save('5');
    final first = (await store.getHistories()).single;
    await save('8');
    final both = await store.getHistories();
    final remaining = await store.removeHistory(first);
    expect(
      (
        both.length,
        remaining.length,
        remaining.firstOrNull?.options.get('sort'),
      ),
      (2, 1, '8'),
    );
  });
}
