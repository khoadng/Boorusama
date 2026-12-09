// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../../foundation/database/indexed_db_store.dart';
import '../../../../../foundation/filesystem.dart';
import '../../../../../foundation/loggers.dart';
import '../types/saved_search.dart';
import '../types/saved_search_repository.dart';

const kSavedSearchDbName = 'saved_searches_db';
const _kIdIndex = 'id';
const _kSeedId = '__seeded__';

final savedSearchRepositoryFactoryProvider =
    Provider<SavedSearchRepositoryFactory>(
      (_) => throw UnimplementedError(
        'savedSearchRepositoryFactoryProvider must be overridden',
      ),
      name: 'savedSearchRepositoryFactoryProvider',
    );

final class IndexedDbSavedSearchRepositoryFactory
    implements SavedSearchRepositoryFactory {
  const IndexedDbSavedSearchRepositoryFactory();

  @override
  Future<SavedSearchRepository> create() async {
    final repository = SavedSearchRepositoryIndexedDb();
    await repository.initialize();
    return repository;
  }

  @override
  Future<void> dispose(SavedSearchRepository repository) async {}
}

SavedSearchRepositoryFactory createProductionSavedSearchRepositoryFactory({
  required AppFileSystem fileSystem,
  required Logger logger,
}) => const IndexedDbSavedSearchRepositoryFactory();

Future<String> getSavedSearchDbPath(AppFileSystem fs) async => '';

class SavedSearchRepositoryIndexedDb implements SavedSearchRepository {
  late final IndexedDbStore _store;
  var _sequence = 0;

  Future<void> initialize() async {
    _store = IndexedDbStore(
      dbName: kSavedSearchDbName,
      storeName: kSavedSearchTable,
    );

    await _store.initialize(
      indexes: [
        const IndexConfig(name: _kIdIndex, keyPath: ['id'], unique: true),
      ],
    );
  }

  @override
  Future<List<SavedSearch>> getAll() async {
    final items = await _store.getAll();

    return [
      for (final item in items)
        if (item['id'] != _kSeedId) SavedSearch.fromMap(item),
    ]..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<SavedSearch?> add(SavedSearchDraft draft) async {
    if (!draft.isValid) return null;

    final search = _fromDraft(draft);
    await _store.add(search.toMap());

    return search;
  }

  @override
  Future<void> update(SavedSearch search) async {
    final key = await _store.findKey(_kIdIndex, search.id);
    if (key == null) return;

    await _store.put(
      search.copyWith(updatedAt: DateTime.now()).toMap(),
      key,
    );
  }

  @override
  Future<void> remove(String id) async {
    final key = await _store.findKey(_kIdIndex, id);
    if (key == null) return;

    await _store.delete(key);
  }

  @override
  Future<bool> isSeeded() async =>
      await _store.getByIndex(_kIdIndex, _kSeedId) != null;

  @override
  Future<void> seed(List<SavedSearchDraft> drafts) async {
    await _store.addAll([
      for (final draft in drafts.where((draft) => draft.isValid))
        _fromDraft(draft).toMap(),
      {'id': _kSeedId},
    ]);
  }

  SavedSearch _fromDraft(SavedSearchDraft draft) {
    final now = DateTime.now();

    return SavedSearch(
      id: '${now.microsecondsSinceEpoch}-${_sequence++}',
      name: switch (draft.name?.trim()) {
        final name? when name.isNotEmpty => name,
        _ => null,
      },
      tags: draft.tags,
      options: draft.options,
      siteUrl: draft.siteUrl,
      booruTypeName: draft.booruTypeName,
      collections: draft.collections,
      typed: draft.typed,
      createdAt: draft.createdAt ?? now,
      updatedAt: draft.updatedAt ?? draft.createdAt ?? now,
    );
  }
}
