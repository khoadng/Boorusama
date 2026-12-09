// Project imports:
import '../types/saved_search.dart';
import '../types/saved_search_repository.dart';

class EmptySavedSearchRepository implements SavedSearchRepository {
  @override
  Future<List<SavedSearch>> getAll() async => [];

  @override
  Future<SavedSearch?> add(SavedSearchDraft draft) async => null;

  @override
  Future<void> update(SavedSearch search) async {}

  @override
  Future<void> remove(String id) async {}

  @override
  Future<bool> isSeeded() async => true;

  @override
  Future<void> seed(List<SavedSearchDraft> drafts) async {}
}
