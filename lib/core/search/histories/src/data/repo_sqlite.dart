// Package imports:
import 'package:flutter_sqlite3_migration/flutter_sqlite3_migration.dart';
import 'package:sqlite3/sqlite3.dart';

// Project imports:
import '../../../../../foundation/database/utils.dart';
import '../../../options/types.dart';
import '../../../selected_tags/types.dart';
import '../types/search_history.dart';
import '../types/search_history_repository.dart';

const _kSearchHistoryVersion = 1;

const _kCreateTable =
    '''
    CREATE TABLE IF NOT EXISTS $kSearchHistoryTable (
      id INTEGER PRIMARY KEY,
      query TEXT NOT NULL,
      type TEXT NOT NULL,
      booru_type_name TEXT NOT NULL,
      site_url TEXT NOT NULL,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      search_count INTEGER DEFAULT 1,
      options TEXT NOT NULL DEFAULT '',
      UNIQUE(query, type, options)
    );
  ''';

const _kCreateIndex =
    '''
    CREATE INDEX IF NOT EXISTS idx_search_history_updated_at
    ON $kSearchHistoryTable (updated_at);
  ''';

class SearchHistoryRepositorySqlite
    with DatabaseUtilsMixin
    implements SearchHistoryRepository {
  SearchHistoryRepositorySqlite({required this.db});

  @override
  final Database db;

  void close() => db.close();

  void initialize() {
    _createTableIfNotExists();
    DbMigrationManager.create(
      db: db,
      targetVersion: _kSearchHistoryVersion,
      migrations: [
        BasicMigration(
          version: 1,
          description: 'Remember search options with each history entry',
          onUp: (context) {
            final columns = context
                .select('PRAGMA table_info($kSearchHistoryTable)')
                .map((row) => row['name'])
                .toSet();
            if (columns.contains('options')) return;

            context
              ..execute(
                'ALTER TABLE $kSearchHistoryTable RENAME TO ${kSearchHistoryTable}_old',
              )
              ..execute(_kCreateTable)
              ..execute('''
                INSERT INTO $kSearchHistoryTable (id, query, type, booru_type_name, site_url, created_at, updated_at, search_count)
                SELECT id, query, type, booru_type_name, site_url, created_at, updated_at, search_count
                FROM ${kSearchHistoryTable}_old
              ''')
              ..execute('DROP TABLE ${kSearchHistoryTable}_old')
              ..execute(_kCreateIndex);
          },
        ),
      ],
    ).runMigrations();
  }

  void _createTableIfNotExists() {
    db
      ..execute(_kCreateTable)
      ..execute(_kCreateIndex);
  }

  @override
  Future<List<SearchHistory>> getHistories() async {
    final result = db.select(
      'SELECT * FROM $kSearchHistoryTable ORDER BY updated_at DESC',
    );

    return result.map((row) {
      return SearchHistory(
        query: row['query'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(
          row['created_at'] as int,
        ),
        updatedAt: DateTime.fromMillisecondsSinceEpoch(
          row['updated_at'] as int,
        ),
        searchCount: row['search_count'] as int,
        queryType: parseQueryType(row['type'] as String?),
        booruTypeName: row['booru_type_name'] as String,
        siteUrl: row['site_url'] as String,
        options: SearchOptionValues.decode(row['options'] as String?),
      );
    }).toList();
  }

  @override
  Future<List<SearchHistory>> addHistory(
    String query, {
    required QueryType queryType,
    required String booruTypeName,
    required String siteUrl,
    SearchOptionValues options = SearchOptionValues.empty,
  }) {
    if (query.isEmpty) return getHistories();

    final now = DateTime.now().toUtc().millisecondsSinceEpoch;

    transaction(() {
      db.execute(
        '''
        INSERT INTO $kSearchHistoryTable (query, created_at, updated_at, search_count, type, booru_type_name, site_url, options)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(query, type, options) DO UPDATE SET
          search_count = search_count + 1,
          updated_at = ? 
        ''',
        [
          query,
          now,
          now,
          1,
          queryType.name,
          booruTypeName,
          siteUrl,
          options.encode(),
          now,
        ],
      );
    });

    return getHistories();
  }

  @override
  Future<List<SearchHistory>> removeHistory(SearchHistory history) {
    transaction(() {
      db.execute(
        'DELETE FROM $kSearchHistoryTable WHERE query = ? AND type = ? AND options = ?',
        [history.query, history.queryType?.name, history.options.encode()],
      );
    });

    return getHistories();
  }

  @override
  Future<bool> clearAll() async {
    transaction(() {
      db.execute('DELETE FROM $kSearchHistoryTable');
    });
    return true;
  }
}
