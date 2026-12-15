// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:flutter_sqlite3_migration/flutter_sqlite3_migration.dart';
import 'package:sqlite3/sqlite3.dart';

// Project imports:
import '../../../../../foundation/database/utils.dart';
import '../types/saved_search.dart';
import '../types/saved_search_repository.dart';

const _kVersion = 1;
const _kCollectionTable = 'saved_search_collections';
const _kMetaTable = 'saved_search_meta';
const _kSeededKey = 'seeded';

class SavedSearchRepositorySqlite extends SavedSearchRepository
    with DatabaseUtilsMixin {
  SavedSearchRepositorySqlite({required this.db});

  @override
  final Database db;

  void close() => db.close();

  void initialize() {
    DbMigrationManager.create(
      db: db,
      targetVersion: _kVersion,
      migrations: [
        BasicMigration(
          version: 1,
          description: 'Give favorites a portable identity for backup and undo',
          onUp: (context) {
            _createTables(context);
            final columns = context.select(
              'PRAGMA table_info($kSavedSearchTable)',
            );
            if (!columns.any((row) => row['name'] == 'stable_id')) {
              context
                ..execute(
                  'ALTER TABLE $kSavedSearchTable ADD COLUMN stable_id TEXT',
                )
                ..execute(
                  'UPDATE $kSavedSearchTable SET stable_id = lower(hex(randomblob(16)))',
                );
            }
            context.execute(
              'CREATE UNIQUE INDEX IF NOT EXISTS saved_search_id ON $kSavedSearchTable(stable_id)',
            );
          },
        ),
      ],
    ).runMigrations();
  }

  void _createTables(MigrationContext context) {
    context
      ..execute('''
        CREATE TABLE IF NOT EXISTS $kSavedSearchTable (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          stable_id TEXT NOT NULL,
          name TEXT,
          tags TEXT NOT NULL,
          options TEXT NOT NULL DEFAULT '',
          site_url TEXT NOT NULL DEFAULT '',
          booru_type_name TEXT NOT NULL DEFAULT '',
          typed INTEGER NOT NULL DEFAULT 0,
          created_at INTEGER NOT NULL,
          updated_at INTEGER NOT NULL
        );
      ''')
      ..execute('''
        CREATE TABLE IF NOT EXISTS $_kCollectionTable (
          saved_search_id INTEGER NOT NULL,
          name TEXT NOT NULL,
          PRIMARY KEY (saved_search_id, name)
        );
      ''')
      ..execute('''
        CREATE TABLE IF NOT EXISTS $_kMetaTable (
          key TEXT PRIMARY KEY,
          value TEXT NOT NULL
        );
      ''');
  }

  @override
  Future<List<SavedSearch>> getAll() async => transaction(_readAll);

  List<SavedSearch> _readAll() {
    final collections = <int, List<String>>{};
    for (final row in db.select(
      'SELECT saved_search_id, name FROM $_kCollectionTable ORDER BY name',
    )) {
      if ((row['saved_search_id'], row['name']) case (
        final int id,
        final String name,
      )) {
        collections.putIfAbsent(id, () => []).add(name);
      } else {
        throw const FormatException('Invalid favorite collection');
      }
    }

    return [
      for (final row in db.select(
        'SELECT * FROM $kSavedSearchTable ORDER BY created_at DESC, id DESC',
      ))
        SavedSearch.fromMap(
          row,
          collections: collections[row['id']] ?? const [],
        ),
    ];
  }

  @override
  Future<T> write<T>(T Function(SavedSearchBatch batch) edit) async =>
      transaction(() {
        final batch = SavedSearchBatch(_readAll());
        final result = edit(batch);
        for (final id in batch.removed) {
          db
            ..execute(
              'DELETE FROM $_kCollectionTable WHERE saved_search_id IN '
              '(SELECT id FROM $kSavedSearchTable WHERE stable_id = ?)',
              [id],
            )
            ..execute('DELETE FROM $kSavedSearchTable WHERE stable_id = ?', [
              id,
            ]);
        }
        _save(batch.changed);
        return result;
      }, immediate: true);

  @override
  Future<bool> isSeeded() async => _isSeeded;

  bool get _isSeeded => db.select(
    'SELECT 1 FROM $_kMetaTable WHERE key = ?',
    [_kSeededKey],
  ).isNotEmpty;

  @override
  Future<void> seed(List<SavedSearchDraft> drafts) async {
    transaction(() {
      if (_isSeeded) return;
      final batch = SavedSearchBatch(_readAll());
      drafts.forEach(batch.add);
      _save(batch.changed);
      final counts = db.select('''
        SELECT (SELECT COUNT(*) FROM $kSavedSearchTable) AS favorites,
               (SELECT COUNT(*) FROM $_kCollectionTable) AS memberships
      ''').single;
      final memberships = batch.rows.fold<int>(
        0,
        (total, search) => total + search.collections.length,
      );
      if (counts['favorites'] != batch.rows.length ||
          counts['memberships'] != memberships) {
        throw const SavedSearchUnavailable('Incomplete favorite migration');
      }
      db.execute(
        'INSERT INTO $_kMetaTable (key, value) VALUES (?, ?)',
        [_kSeededKey, '1'],
      );
    }, immediate: true);
  }

  void _save(Iterable<SavedSearch> changes) {
    if (changes.isEmpty) return;
    final statements = <PreparedStatement>[];
    PreparedStatement prepare(String sql) {
      final statement = db.prepare(sql);
      statements.add(statement);
      return statement;
    }

    try {
      final save = prepare('''
        INSERT INTO $kSavedSearchTable
          (stable_id, name, tags, options, site_url, booru_type_name, typed, created_at, updated_at)
        VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
        ON CONFLICT(stable_id) DO UPDATE SET
          name = excluded.name, tags = excluded.tags, options = excluded.options,
          site_url = excluded.site_url, booru_type_name = excluded.booru_type_name,
          typed = excluded.typed, updated_at = excluded.updated_at
        RETURNING id
      ''');
      final clear = prepare(
        'DELETE FROM $_kCollectionTable WHERE saved_search_id = ?',
      );
      final add = prepare(
        'INSERT INTO $_kCollectionTable (saved_search_id, name) VALUES (?, ?)',
      );
      for (final search in changes) {
        final id = save.select([
          search.id,
          search.name,
          jsonEncode(search.tags),
          search.options.encode(),
          search.siteUrl,
          search.booruTypeName,
          if (search.typed) 1 else 0,
          search.createdAt.millisecondsSinceEpoch,
          search.updatedAt.millisecondsSinceEpoch,
        ]).single['id'];
        clear.execute([id]);
        for (final name in search.collections) {
          add.execute([id, name]);
        }
      }
    } finally {
      for (final statement in statements) {
        statement.close();
      }
    }
  }
}
