// Project imports:
import 'saved_search.dart';

const kSavedSearchTable = 'saved_searches';

abstract class SavedSearchRepository {
  Future<List<SavedSearch>> getAll();
  Future<SavedSearch?> add(SavedSearchDraft draft);
  Future<void> update(SavedSearch search);
  Future<void> remove(String id);
  Future<bool> isSeeded();
  Future<void> seed(List<SavedSearchDraft> drafts);
}

abstract interface class SavedSearchRepositoryFactory {
  Future<SavedSearchRepository> create();

  Future<void> dispose(SavedSearchRepository repository);
}
