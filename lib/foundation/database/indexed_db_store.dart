// Dart imports:
import 'dart:async';
import 'dart:js_interop';

// Package imports:
import 'package:web/web.dart' as web;

class IndexedDbStore {
  IndexedDbStore({
    required this.dbName,
    required this.storeName,
    this.version = 1,
  });

  final String dbName;
  final String storeName;
  final int version;

  late final web.IDBDatabase _db;

  void close() => _db.close();

  Future<void> initialize({
    List<IndexConfig> indexes = const [],
    bool autoIncrement = true,
    Map<String, Object> backfill = const {},
  }) async {
    final request = web.window.indexedDB.open(dbName, version);
    final opened = Completer<web.IDBDatabase>();
    request.onblocked = (web.Event event) {
      if (opened.isCompleted) return;
      opened.completeError(
        Exception('Another tab is blocking the database upgrade'),
      );
    }.toJS;
    request.onerror = (web.Event event) {
      if (opened.isCompleted) return;
      opened.completeError(Exception('IndexedDB error: ${request.error}'));
    }.toJS;
    request.onsuccess = (web.Event event) {
      final db = request.result! as web.IDBDatabase;
      if (opened.isCompleted) {
        db.close();
        return;
      }
      opened.complete(db);
    }.toJS;
    request.onupgradeneeded = (web.IDBVersionChangeEvent event) {
      // A previously blocked open may resume after the error was displayed.
      if (opened.isCompleted) {
        request.transaction!.abort();
        return;
      }
      final db = request.result! as web.IDBDatabase;
      final existing = db.objectStoreNames.contains(storeName);
      final store = existing
          ? request.transaction!.objectStore(storeName)
          : db.createObjectStore(
              storeName,
              web.IDBObjectStoreParameters(autoIncrement: autoIncrement),
            );

      for (final index in indexes) {
        if (store.indexNames.contains(index.name)) {
          store.deleteIndex(index.name);
        }
        store.createIndex(
          index.name,
          index.keyPath.length == 1
              ? index.keyPath.first.toJS
              : index.keyPath.map((k) => k.toJS).toList().toJS,
          web.IDBIndexParameters(unique: index.unique),
        );
      }

      // IndexedDB skips rows that lack any part of a compound index key.
      if (existing && backfill.isNotEmpty) {
        final rows = store.openCursor();
        rows.onsuccess = (web.Event event) {
          final cursor = rows.result as web.IDBCursorWithValue?;
          if (cursor == null) return;
          final value = cursor.value.dartify()! as Map<Object?, Object?>;
          if (backfill.keys.any((key) => !value.containsKey(key))) {
            cursor.update({...backfill, ...value}.jsify());
          }
          cursor.continue_();
        }.toJS;
      }
    }.toJS;

    _db = await opened.future;
    _db.onversionchange = ((web.Event event) => close()).toJS;
  }

  JSAny _toJsKey(Object key) => switch (key) {
    final List list => list.map((e) => e.toString().toJS).toList().toJS,
    final num number => number.toJS,
    _ => key.toString().toJS,
  };

  /// Get a value by index.
  Future<Map<Object?, Object?>?> getByIndex(
    String indexName,
    Object key,
  ) async {
    final transaction = _db.transaction(storeName.toJS, 'readonly');
    final objectStore = transaction.objectStore(storeName);
    final index = objectStore.index(indexName);
    final request = index.get(_toJsKey(key));

    final result = await _requestResult(request);
    return result.dartify() as Map<Object?, Object?>?;
  }

  /// Get all values from the store, optionally sorted by an index.
  Future<List<Map<Object?, Object?>>> getAll({
    String? indexName,
    String direction = 'next',
  }) async {
    final transaction = _db.transaction(storeName.toJS, 'readonly');
    final objectStore = transaction.objectStore(storeName);

    final request = indexName == null
        ? objectStore.getAll()
        : objectStore.index(indexName).getAll();
    final result = await _requestResult(request);
    final values = result.dartify()! as List<Object?>;
    return [
      for (final item in direction == 'prev' ? values.reversed : values)
        if (item is Map<Object?, Object?>)
          item
        else
          throw const FormatException('Invalid database record'),
    ];
  }

  /// The read and all edits run in the same readwrite transaction. Queue the
  /// writes inside the success callback before returning to the event loop.
  Future<T> write<T>(
    T Function(IndexedDbWrite batch) edit, {
    String? indexName,
    Object? indexKey,
  }) async {
    final transaction = _db.transaction(storeName.toJS, 'readwrite');
    final store = transaction.objectStore(storeName);
    final index = indexName == null ? null : store.index(indexName);
    final key = indexKey == null ? null : _toJsKey(indexKey);
    final keys = index?.getAllKeys(key) ?? store.getAllKeys();
    final rows = index?.getAll(key) ?? store.getAll();
    late T result;
    Object? failure;
    StackTrace? trace;

    // Requests in a transaction finish in order, so keys is ready here.
    rows.onsuccess = (web.Event event) {
      try {
        final ids = keys.result.dartify()! as List<Object?>;
        final values = rows.result.dartify()! as List<Object?>;
        result = edit(
          IndexedDbWrite._(store, {
            for (var i = 0; i < values.length; i++)
              ids[i]!: values[i]! as Map<Object?, Object?>,
          }),
        );
      } catch (e, stack) {
        failure = e;
        trace = stack;
        transaction.abort();
      }
    }.toJS;

    try {
      await _transactionComplete(transaction);
    } catch (error) {
      if (failure case final original?) {
        Error.throwWithStackTrace(original, trace!);
      }
      rethrow;
    }
    return result;
  }

  /// Clear all values from the store.
  Future<void> clear() async {
    final transaction = _db.transaction(storeName.toJS, 'readwrite');
    final objectStore = transaction.objectStore(storeName);
    objectStore.clear();

    await _transactionComplete(transaction);
  }

  Future<JSAny?> _requestResult(web.IDBRequest request) {
    final completer = Completer<JSAny?>();
    request.onsuccess = (web.Event event) {
      completer.complete(request.result);
    }.toJS;
    request.onerror = (web.Event event) {
      completer.completeError(Exception('IndexedDB error: ${request.error}'));
    }.toJS;
    return completer.future;
  }

  Future<void> _transactionComplete(web.IDBTransaction transaction) {
    final completer = Completer<void>();

    transaction.oncomplete = (web.Event event) {
      completer.complete();
    }.toJS;

    transaction.onabort = (web.Event event) {
      completer.completeError(
        Exception('Transaction error: ${transaction.error}'),
      );
    }.toJS;

    return completer.future;
  }
}

class IndexedDbWrite {
  IndexedDbWrite._(this._store, this.rows);

  final web.IDBObjectStore _store;
  final Map<Object, Map<Object?, Object?>> rows;

  void add(Map<String, Object> value) => _store.add(value.jsify());
  void put(Object key, Map<String, Object> value) =>
      _store.put(value.jsify(), key.jsify());
  void delete(Object key) => _store.delete(key.jsify());
}

class IndexConfig {
  const IndexConfig({
    required this.name,
    required this.keyPath,
    this.unique = false,
  });

  final String name;
  final List<String> keyPath;
  final bool unique;
}
