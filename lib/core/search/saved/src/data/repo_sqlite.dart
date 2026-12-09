// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:flutter_sqlite3_migration/flutter_sqlite3_migration.dart';
import 'package:sqlite3/sqlite3.dart';

// Project imports:
import '../../../../../foundation/database/utils.dart';
import '../types/saved_search.dart';
import '../types/saved_search_repository.dart';

const _kVersion = 0;
const _kCollectionTable = 'saved_search_collections';
const _kMetaTable = 'saved_search_meta';
const _kSeededKey = 'seeded';

class SavedSearchRepositorySqlite
    with DatabaseUtilsMixin
    implements SavedSearchRepository {
  SavedSearchRepositorySqlite({required this.db});

  @override
  final Database db;

  void close() => db.close();

  void initialize() {
    db
      ..execute('''
        CREATE TABLE IF NOT EXISTS $kSavedSearchTable (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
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
    DbMigrationManager.create(
      db: db,
      targetVersion: _kVersion,
      migrations: [],
    ).runMigrations();
  }

  @override
  Future<List<SavedSearch>> getAll() async {
    final collections = <int, List<String>>{};
    for (final row in db.select(
      'SELECT saved_search_id, name FROM $_kCollectionTable ORDER BY name',
    )) {
      if ((row['saved_search_id'], row['name']) case (
        final int id,
        final String name,
      )) {
        collections.putIfAbsent(id, () => []).add(name);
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
  Future<SavedSearch?> add(SavedSearchDraft draft) async {
    if (!draft.isValid) return null;

    late final int id;
    transaction(() => id = _insert(draft));

    return (await getAll()).where((e) => e.id == id.toString()).firstOrNull;
  }

  @override
  Future<void> update(SavedSearch search) async {
    final id = int.tryParse(search.id);
    if (id == null) return;

    transaction(() {
      db.execute(
        '''
        UPDATE $kSavedSearchTable
        SET name = ?, tags = ?, options = ?, site_url = ?, booru_type_name = ?, typed = ?, updated_at = ?
        WHERE id = ?
        ''',
        [
          search.name,
          jsonEncode(search.tags),
          search.options.encode(),
          search.siteUrl,
          search.booruTypeName,
          if (search.typed) 1 else 0,
          DateTime.now().millisecondsSinceEpoch,
          id,
        ],
      );
      _replaceCollections(id, search.collections);
    });
  }

  @override
  Future<void> remove(String id) async {
    final key = int.tryParse(id);
    if (key == null) return;

    transaction(() {
      db
        ..execute('DELETE FROM $kSavedSearchTable WHERE id = ?', [key])
        ..execute(
          'DELETE FROM $_kCollectionTable WHERE saved_search_id = ?',
          [key],
        );
    });
  }

  @override
  Future<bool> isSeeded() async => db.select(
    'SELECT 1 FROM $_kMetaTable WHERE key = ?',
    [_kSeededKey],
  ).isNotEmpty;

  @override
  Future<void> seed(List<SavedSearchDraft> drafts) async {
    transaction(() {
      drafts.where((draft) => draft.isValid).forEach(_insert);
      db.execute(
        'INSERT OR REPLACE INTO $_kMetaTable (key, value) VALUES (?, ?)',
        [_kSeededKey, '1'],
      );
    });
  }

  int _insert(SavedSearchDraft draft) {
    final now = DateTime.now().millisecondsSinceEpoch;
    db.execute(
      '''
      INSERT INTO $kSavedSearchTable (name, tags, options, site_url, booru_type_name, typed, created_at, updated_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
      ''',
      [
        switch (draft.name?.trim()) {
          final name? when name.isNotEmpty => name,
          _ => null,
        },
        jsonEncode(draft.tags),
        draft.options.encode(),
        draft.siteUrl,
        draft.booruTypeName,
        if (draft.typed) 1 else 0,
        draft.createdAt?.millisecondsSinceEpoch ?? now,
        (draft.updatedAt ?? draft.createdAt)?.millisecondsSinceEpoch ?? now,
      ],
    );
    final id = db.lastInsertRowId;
    _replaceCollections(id, draft.collections);

    return id;
  }

  void _replaceCollections(int id, List<String> collections) {
    db.execute(
      'DELETE FROM $_kCollectionTable WHERE saved_search_id = ?',
      [id],
    );
    for (final name in {
      for (final name in collections)
        if (name.trim().isNotEmpty) name.trim(),
    }) {
      db.execute(
        'INSERT INTO $_kCollectionTable (saved_search_id, name) VALUES (?, ?)',
        [id, name],
      );
    }
  }
}
