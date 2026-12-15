// Project imports:
import '../../../../../foundation/database/indexed_db_store.dart';
import '../../../../../foundation/filesystem.dart';
import '../../../../../foundation/loggers.dart';
import '../types/saved_search.dart';
import '../types/saved_search_repository.dart';

const kSavedSearchDbName = 'saved_searches_db';
const _kIdIndex = 'id';
const _kSeedId = '__seeded__';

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
  Future<void> dispose(SavedSearchRepository repository) async {
    if (repository is SavedSearchRepositoryIndexedDb) repository.close();
  }
}

SavedSearchRepositoryFactory createProductionSavedSearchRepositoryFactory({
  required AppFileSystem fileSystem,
  required Logger logger,
}) => const IndexedDbSavedSearchRepositoryFactory();

Future<String> getSavedSearchDbPath(AppFileSystem fs) async => '';

class SavedSearchRepositoryIndexedDb extends SavedSearchRepository {
  late final IndexedDbStore _store;
  void close() => _store.close();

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
  Future<T> write<T>(T Function(SavedSearchBatch batch) edit) =>
      _store.write((tx) {
        final keys = {
          for (final entry in tx.rows.entries) entry.value['id']: entry.key,
        };
        final batch = SavedSearchBatch([
          for (final row in tx.rows.values)
            if (row['id'] != _kSeedId) SavedSearch.fromMap(row),
        ]);
        final result = edit(batch);
        for (final id in batch.removed) {
          tx.delete(keys[id]!);
        }
        for (final search in batch.changed) {
          if (keys[search.id] case final key?) {
            tx.put(key, search.toMap());
          } else {
            tx.add(search.toMap());
          }
        }
        return result;
      });

  @override
  Future<bool> isSeeded() async =>
      await _store.getByIndex(_kIdIndex, _kSeedId) != null;

  @override
  Future<void> seed(List<SavedSearchDraft> drafts) => _store.write((tx) {
    if (tx.rows.values.any((row) => row['id'] == _kSeedId)) return;
    for (final draft in drafts) {
      tx.add(SavedSearch.fromDraft(draft).toMap());
    }
    tx.add({'id': _kSeedId});
  });
}
