// Package imports:
import 'package:flutter_sqlite3_migration/flutter_sqlite3_migration.dart';
import 'package:sqlite3/sqlite3.dart';

// Project imports:
import '../../../../../foundation/database/utils.dart';
import '../../../options/types.dart';
import '../../../selected_tags/types.dart';
import '../types/search_history.dart';
import '../types/search_history_repository.dart';

const _kSearchHistoryVersion = 2;
const _kIdentity = 'query, type, options, booru_type_name, site_url';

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
      UNIQUE($_kIdentity)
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
    final previousVersion = db.userVersion;
    final recoverV1 = previousVersion == 1 && _hasV1Schema();
    DbMigrationManager.create(
      db: db,
      targetVersion: _kSearchHistoryVersion,
      // The former migration manager could commit v1 before recording success.
      mode: recoverV1 ? MigrationMode.repair : MigrationMode.strict,
      migrations: [
        BasicMigration(
          version: 1,
          description: 'Remember search options with each history entry',
          onUp: (context) {
            context
              ..execute(_kCreateTable)
              ..execute(_kCreateIndex);
            final columns = context.select(
              'PRAGMA table_info($kSearchHistoryTable)',
            );
            if (!columns.any((row) => row['name'] == 'options')) {
              context.execute(
                "ALTER TABLE $kSearchHistoryTable ADD COLUMN options TEXT NOT NULL DEFAULT ''",
              );
            }
          },
        ),
        BasicMigration(
          version: 2,
          description: 'Keep option variants separate across sites and engines',
          onUp: (context) {
            if (_hasUniqueKey(_kIdentity)) return;
            const columns =
                'id, query, type, booru_type_name, site_url, created_at, updated_at, search_count, options';
            context
              ..execute(
                'ALTER TABLE $kSearchHistoryTable RENAME TO ${kSearchHistoryTable}_old',
              )
              ..execute(_kCreateTable)
              ..execute('''
                INSERT INTO $kSearchHistoryTable ($columns)
                SELECT $columns FROM ${kSearchHistoryTable}_old
              ''')
              ..execute('DROP TABLE ${kSearchHistoryTable}_old')
              ..execute(_kCreateIndex);
          },
        ),
      ],
    ).runMigrations();
  }

  bool _hasUniqueKey(String columns) => db
      .select(
        'PRAGMA index_list($kSearchHistoryTable)',
      )
      .any(
        (index) =>
            index['unique'] == 1 &&
            index['partial'] == 0 &&
            db
                    .select(
                      'SELECT name FROM pragma_index_info(?) ORDER BY seqno',
                      [index['name']],
                    )
                    .map((row) => row['name'])
                    .join(', ') ==
                columns,
      );

  bool _hasV1Schema() {
    final columns = db.select('PRAGMA table_info($kSearchHistoryTable)');
    const expected = [
      ('id', 'INTEGER', 0, 1, null),
      ('query', 'TEXT', 1, 0, null),
      ('type', 'TEXT', 1, 0, null),
      ('booru_type_name', 'TEXT', 1, 0, null),
      ('site_url', 'TEXT', 1, 0, null),
      ('created_at', 'INTEGER', 1, 0, null),
      ('updated_at', 'INTEGER', 1, 0, null),
      ('search_count', 'INTEGER', 0, 0, '1'),
      ('options', 'TEXT', 1, 0, "''"),
    ];
    return columns.length == expected.length &&
        columns.indexed.every((entry) {
          final (i, row) = entry;
          return (
                row['name'],
                row['type'],
                row['notnull'],
                row['pk'],
                row['dflt_value'],
              ) ==
              expected[i];
        }) &&
        _hasUniqueKey('query, type, options') &&
        db
                .select('PRAGMA index_info(idx_search_history_updated_at)')
                .singleOrNull?['name'] ==
            'updated_at';
  }

  @override
  Future<List<SearchHistory>> getHistories() async {
    final result = db.select(
      'SELECT * FROM $kSearchHistoryTable ORDER BY updated_at DESC, id DESC',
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
        options: SearchOptionValues.parse(row['options'] as String),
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
        ON CONFLICT($_kIdentity) DO UPDATE SET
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
        '''
        DELETE FROM $kSearchHistoryTable
        WHERE query = ? AND type = ? AND options = ? AND booru_type_name = ? AND site_url = ?
        ''',
        [
          history.query,
          history.queryType?.name,
          history.options.encode(),
          history.booruTypeName,
          history.siteUrl,
        ],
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
