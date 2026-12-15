// Project imports:
import '../../../../../foundation/database/indexed_db_store.dart';
import '../../../../../foundation/filesystem.dart';
import '../../../../../foundation/loggers.dart';
import '../../../options/types.dart';
import '../../../selected_tags/types.dart';
import '../types/search_history.dart';
import '../types/search_history_repository.dart';
import '../types/search_history_repository_factory.dart';

const kSearchHistoryDbName = 'search_history_db';
const _kQueryTypeIndex = 'query_type';
const _kUpdatedAtIndex = 'updated_at';

final class IndexedDbSearchHistoryRepositoryFactory
    implements SearchHistoryRepositoryFactory {
  const IndexedDbSearchHistoryRepositoryFactory();

  @override
  Future<SearchHistoryRepository> create() async {
    final repository = SearchHistoryRepositoryIndexedDb();
    await repository.initialize();
    return repository;
  }

  @override
  Future<void> dispose(SearchHistoryRepository repository) async {
    if (repository is SearchHistoryRepositoryIndexedDb) repository.close();
  }
}

SearchHistoryRepositoryFactory createProductionSearchHistoryRepositoryFactory({
  required AppFileSystem fileSystem,
  required Logger logger,
}) => const IndexedDbSearchHistoryRepositoryFactory();

Future<String> getSearchHistoryDbPath(AppFileSystem fs) async {
  return '';
}

class SearchHistoryRepositoryIndexedDb implements SearchHistoryRepository {
  late final IndexedDbStore _store;

  void close() => _store.close();

  Future<void> initialize() async {
    _store = IndexedDbStore(
      dbName: kSearchHistoryDbName,
      version: 2,
      storeName: kSearchHistoryTable,
    );

    await _store.initialize(
      backfill: const {'options': '', 'booru_type_name': '', 'site_url': ''},
      indexes: [
        const IndexConfig(
          name: _kQueryTypeIndex,
          keyPath: ['query', 'type', 'options', 'booru_type_name', 'site_url'],
          unique: true,
        ),
        const IndexConfig(
          name: _kUpdatedAtIndex,
          keyPath: ['updated_at'],
        ),
      ],
    );
  }

  @override
  Future<List<SearchHistory>> getHistories() async {
    final items = await _store.getAll(
      indexName: _kUpdatedAtIndex,
      direction: 'prev',
    );
    return items.map(SearchHistory.fromMap).toList();
  }

  @override
  Future<List<SearchHistory>> addHistory(
    String query, {
    required QueryType queryType,
    required String booruTypeName,
    required String siteUrl,
    SearchOptionValues options = SearchOptionValues.empty,
  }) async {
    if (query.isEmpty) return getHistories();

    final history = SearchHistory.now(
      query,
      queryType,
      booruTypeName: booruTypeName,
      siteUrl: siteUrl,
      options: options,
    );
    await _store.write<void>(
      (tx) {
        final entry = tx.rows.entries.singleOrNull;
        if (entry == null) {
          tx.add(history.toMap());
        } else {
          final existing = SearchHistory.fromMap(entry.value);
          tx.put(
            entry.key,
            existing
                .copyWith(
                  updatedAt: history.updatedAt,
                  searchCount: existing.searchCount + 1,
                )
                .toMap(),
          );
        }
      },
      indexName: _kQueryTypeIndex,
      indexKey: _key(history),
    );

    return getHistories();
  }

  @override
  Future<List<SearchHistory>> removeHistory(SearchHistory history) async {
    await _store.write<void>(
      (tx) {
        tx.rows.keys.forEach(tx.delete);
      },
      indexName: _kQueryTypeIndex,
      indexKey: _key(history),
    );
    return getHistories();
  }

  List<String> _key(SearchHistory history) => [
    history.query,
    history.queryType?.name ?? '',
    history.options.encode(),
    history.booruTypeName,
    history.siteUrl,
  ];

  @override
  Future<bool> clearAll() async {
    await _store.clear();
    return true;
  }
}
