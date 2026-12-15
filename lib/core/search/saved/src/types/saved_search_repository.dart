// Project imports:
import 'saved_search.dart';

const kSavedSearchTable = 'saved_searches';

abstract class SavedSearchRepository {
  Future<List<SavedSearch>> getAll();
  Future<bool> isSeeded();
  Future<void> seed(List<SavedSearchDraft> drafts);

  /// Run the entire read, decision and write in one storage transaction.
  /// The callback is synchronous so IndexedDB cannot auto-commit mid-edit.
  Future<T> write<T>(T Function(SavedSearchBatch batch) edit);

  Future<SavedSearch?> add(SavedSearchDraft draft) =>
      write((batch) => batch.add(draft));

  Future<void> update(SavedSearch search) =>
      write((batch) => batch.update(search));

  Future<void> remove(String id) => write((batch) => batch.remove(id));
}

class SavedSearchBatch {
  SavedSearchBatch(Iterable<SavedSearch> searches)
    : _rows = {for (final search in searches) search.id: search};

  final Map<String, SavedSearch> _rows;
  final _changed = <String, SavedSearch>{};
  final _removed = <String>{};

  Iterable<SavedSearch> get rows => _rows.values;
  Iterable<SavedSearch> get changed => _changed.values;
  Iterable<String> get removed => _removed;
  SavedSearch? operator [](String id) => _rows[id];

  SavedSearch add(SavedSearchDraft draft) {
    final search = SavedSearch.fromDraft(draft);
    if (_rows.containsKey(search.id)) {
      throw const FormatException('Duplicate favorite ID');
    }
    _rows[search.id] = _changed[search.id] = search;
    return search;
  }

  void update(SavedSearch search) {
    if (!SavedSearchDraft.fromSearch(search).isValid) {
      throw const FormatException('Invalid favorite');
    }
    if (!_rows.containsKey(search.id)) {
      throw const SavedSearchUnavailable('Favorite no longer exists');
    }
    final updated = search.copyWith(
      collections: cleanSearchCollections(search.collections),
      updatedAt: DateTime.now(),
    );
    _rows[search.id] = _changed[search.id] = updated;
  }

  void remove(String id) {
    if (_rows.remove(id) == null) return;
    _changed.remove(id);
    _removed.add(id);
  }
}

class SavedSearchChanged implements Exception {
  const SavedSearchChanged();
}

class SavedSearchUnavailable implements Exception {
  const SavedSearchUnavailable(this.message);

  final String message;

  @override
  String toString() => message;
}

abstract interface class SavedSearchRepositoryFactory {
  Future<SavedSearchRepository> create();

  Future<void> dispose(SavedSearchRepository repository);
}
