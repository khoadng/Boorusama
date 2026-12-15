// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:uuid/uuid.dart';

// Project imports:
import '../../../options/types.dart';
import 'saved_search.dart';
import 'saved_search_repository.dart';

typedef _Terms = (String, bool, SearchOptionValues);
typedef _Key = (String, String, _Terms, String?);

_Terms _terms(SavedSearchDraft draft) =>
    (jsonEncode(draft.tags), draft.typed, draft.options);

_Key _key(SavedSearchDraft draft) =>
    (draft.siteUrl, draft.booruTypeName, _terms(draft), draft.name);

typedef SavedSearchImportResult = ({
  int inserted,
  int updated,
  int unchanged,
  int conflicts,
});

/// IDs identify full backups. Older exports only have the exact query, scope,
/// engine and name. Only legacy tag lists may match across sites.
class SavedSearchImportIndex {
  SavedSearchImportIndex(Iterable<SavedSearch> searches) {
    searches.forEach(_index);
  }

  final _byId = <String, SavedSearch>{};
  final _exact = <_Key, SavedSearch>{};
  final _legacy = <_Terms, SavedSearch?>{};

  void _index(SavedSearch search) {
    final draft = SavedSearchDraft.fromSearch(search);
    final key = _key(draft);
    _byId[search.id] = search;
    _exact[key] = search;
    _legacy.update(
      key.$3,
      (old) => old?.id == search.id ? search : null,
      ifAbsent: () => search,
    );
  }

  bool _isMigratedTag(SavedSearchDraft draft) =>
      draft.id != null &&
      draft.isEverywhere &&
      draft.booruTypeName.isEmpty &&
      draft.name == null;

  // The same ID can arrive with edits made independently on another device.
  // Give each different version a repeatable ID. Matching by title or query
  // here could update an unrelated favorite with exactly the same text.
  String? _resolveId(SavedSearchDraft draft) {
    var id = draft.id;
    while (true) {
      final local = _byId[id];
      if (local == null ||
          _key(SavedSearchDraft.fromSearch(local)) == _key(draft)) {
        return id;
      }
      id = const Uuid().v5(
        Namespace.url.value,
        jsonEncode([
          'boorusama/saved-search',
          id,
          draft.siteUrl,
          draft.booruTypeName,
          draft.tags,
          draft.typed,
          draft.options.encode(),
          draft.name,
        ]),
      );
    }
  }

  SavedSearch? match(SavedSearchDraft draft) =>
      _match(draft, _resolveId(draft));

  SavedSearch? _match(
    SavedSearchDraft draft,
    String? id, {
    bool ambiguous = false,
  }) {
    if (id != null) {
      if (_byId[id] case final existing?) return existing;
      // Two devices migrating the same Hive tag can assign different IDs.
      // This exception must never combine distinct rows in a full backup.
      if (id != draft.id || ambiguous || !_isMigratedTag(draft)) return null;
    }
    final key = _key(draft);
    return _exact[key] ?? (draft.legacy ? _legacy[key.$3] : null);
  }

  SavedSearchImportResult apply(
    SavedSearchBatch batch,
    List<SavedSearchDraft> drafts,
  ) {
    var inserted = 0;
    var updated = 0;
    var conflicts = 0;
    final legacyTerms = <_Terms>{};
    final ambiguous = <_Terms>{};
    for (final draft in drafts.where(_isMigratedTag)) {
      final terms = _terms(draft);
      if (!legacyTerms.add(terms)) ambiguous.add(terms);
    }
    for (final draft in drafts) {
      final id = _resolveId(draft);
      final existing = _match(
        draft,
        id,
        ambiguous: _isMigratedTag(draft) && ambiguous.contains(_terms(draft)),
      );
      if (existing == null) {
        final conflict = id != draft.id;
        _index(batch.add(conflict ? draft.copyWith(id: () => id) : draft));
        if (conflict) conflicts++;
        inserted++;
        continue;
      }
      final collections = {...existing.collections, ...draft.collections};
      if (collections.length == existing.collections.length) continue;
      batch.update(existing.copyWith(collections: collections.toList()));
      _index(batch[existing.id]!);
      updated++;
    }
    return (
      inserted: inserted,
      updated: updated,
      unchanged: drafts.length - inserted - updated,
      conflicts: conflicts,
    );
  }
}
