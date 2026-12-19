// Package imports:
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../foundation/riverpod/riverpod.dart';
import '../../../cache/misc_data_store.dart';
import '../../../configs/config/providers.dart';
import '../../../tags/favorites/providers.dart';
import '../../queries/providers.dart';
import '../../queries/types.dart';
import 'data/providers.dart';
import 'types/saved_search.dart';
import 'types/saved_search_import.dart';
import 'types/saved_search_repository.dart';

const kSearchSelectedFavoriteTagLabelKey = 'search_selected_favorite_tag';

const _migrationKey = 'favorites_copied_to_saved_searches';

class SavedSearchRecoveryRequired extends SavedSearchUnavailable {
  const SavedSearchRecoveryRequired()
    : super('Saved searches store is missing');
}

final _storeProvider = FutureProvider<SavedSearchRepository>((ref) {
  final factory = ref.watch(savedSearchRepositoryFactoryProvider);
  return ref.manageResource(factory.create(), factory.dispose);
});

final savedSearchRepoProvider = FutureProvider<SavedSearchRepository>((
  ref,
) async {
  final marker = ref.watch(miscDataStoreProvider);
  final repository = await ref.watch(_storeProvider.future);
  final migrated = marker.get(_migrationKey) == '1';

  if (!await repository.isSeeded()) {
    // If only the new store disappeared, the retained Hive copy may include
    // favorites the user subsequently deleted. Recovery must be explicit.
    if (migrated) throw const SavedSearchRecoveryRequired();
    await repository.seed(await _legacyDrafts(ref));
  }
  if (!migrated) await marker.put(_migrationKey, '1');
  return repository;
});

Future<List<SavedSearchDraft>> _legacyDrafts(Ref ref) async {
  final old = await ref.read(favoriteTagRepoProvider.future);
  return (await old.getAll()).map(SavedSearchDraft.fromFavorite).toList();
}

final savedSearchesProvider =
    AsyncNotifierProvider<SavedSearchesNotifier, List<SavedSearch>>(
      SavedSearchesNotifier.new,
    );

final savedSearchesOnSiteProvider = Provider<List<SavedSearch>>((ref) {
  final siteUrl = savedSearchSiteOf(ref.watchConfigAuth.url);
  final searches = ref.watch(savedSearchesProvider).valueOrNull ?? const [];

  return [
    for (final search in searches)
      if (search.isShownOn(siteUrl)) search,
  ];
});

class SavedSearchesNotifier extends AsyncNotifier<List<SavedSearch>> {
  @override
  Future<List<SavedSearch>> build() async =>
      (await ref.watch(savedSearchRepoProvider.future)).getAll();

  void retry() => ref.invalidate(_storeProvider);

  Future<void> recover({required bool fromLegacy}) async {
    final store = await ref.read(_storeProvider.future);
    if (!await store.isSeeded()) {
      await store.seed(fromLegacy ? await _legacyDrafts(ref) : const []);
    }
    ref.invalidate(savedSearchRepoProvider);
  }

  Future<T> _write<T>(T Function(SavedSearchBatch batch) edit) async {
    await future;
    final repo = await ref.read(savedSearchRepoProvider.future);
    try {
      final result = await repo.write(edit);
      await _reload(repo);
      return result;
    } on SavedSearchChanged {
      await _reload(repo);
      rethrow;
    }
  }

  var _reloadVersion = 0;

  Future<void> _reload(SavedSearchRepository repo) async {
    final version = ++_reloadVersion;
    final result = await AsyncValue.guard(repo.getAll);
    if (version == _reloadVersion) state = result;
    if (result.hasError) {
      Error.throwWithStackTrace(result.error!, result.stackTrace!);
    }
  }

  QueryLanguage _languageFor(String booruTypeName) =>
      ref.read(queryLanguageByNameProvider(booruTypeName));

  Future<void> save(SavedSearch search, {SavedSearch? original}) => _write((
    batch,
  ) {
    final previous = batch[search.id];
    if (previous == null || (original != null && original != previous)) {
      throw const SavedSearchChanged();
    }

    // A metadata edit must never absorb another record. Only a deliberate
    // query edit within one scope can coalesce otherwise identical favorites.
    final queryChanged =
        !listEquals(search.tags, previous.tags) ||
        search.typed != previous.typed ||
        search.options != previous.options;
    if (queryChanged &&
        search.siteUrl == previous.siteUrl &&
        search.booruTypeName == previous.booruTypeName) {
      final draft = SavedSearchDraft.fromSearch(search);
      final language = _languageFor(search.booruTypeName);
      final target = batch.rows
          .where(
            (e) =>
                e.id != search.id &&
                e.name == search.name &&
                e.isSameAs(draft, language: language),
          )
          .singleOrNull;
      if (target != null) {
        batch
          ..update(
            target.copyWith(
              collections: [...target.collections, ...search.collections],
            ),
          )
          ..remove(search.id);
        return;
      }
    }
    batch.update(search);
  });

  Future<void> remove(SavedSearch search) => _write((batch) {
    if (batch[search.id] != search) throw const SavedSearchChanged();
    batch.remove(search.id);
  });

  Future<void> saveDraft(SavedSearchDraft draft) => addOrMerge(draft);

  Future<void> addOrMerge(SavedSearchDraft draft) => _write((batch) {
    final language = _languageFor(draft.booruTypeName);
    final matches = batch.rows.where(
      (e) => e.name == draft.name && e.isSameAs(draft, language: language),
    );
    if (matches.firstOrNull case final match?) {
      final additions = draft.collections.where(
        (name) => !match.collections.contains(name),
      );
      if (additions.isEmpty) return;
      if (matches.singleOrNull == null) throw const SavedSearchChanged();
      // Two simultaneous additions must both keep their memberships.
      batch.update(
        match.copyWith(collections: [...match.collections, ...additions]),
      );
      return;
    }
    // An unchanged, unnamed legacy tag is already available on this site.
    if (draft.name == null &&
        draft.collections.isEmpty &&
        batch.rows.any(
          (e) =>
              e.isEverywhere &&
              e.booruTypeName.isEmpty &&
              e.name == null &&
              e.hasSearch(
                draft.tags,
                draft.options,
                typed: draft.typed,
                language: language,
              ),
        )) {
      return;
    }
    batch.add(draft);
  });

  Future<void> restore(SavedSearch search) => _write((batch) {
    final draft = SavedSearchDraft.fromSearch(search);
    SavedSearchImportIndex(batch.rows).apply(batch, [draft]);
  });

  Future<void> renameCollection(String from, String to) async {
    final name = to.trim();
    if (from.isEmpty || name.isEmpty || from == name) return;
    await _updateCollections(from, name);
  }

  Future<void> removeCollection(String collection) =>
      _updateCollections(collection, null);

  Future<int> importDrafts(List<SavedSearchDraft> drafts) async {
    final result = await importWithReport(drafts);
    return result.inserted + result.updated;
  }

  Future<SavedSearchImportResult> importWithReport(
    List<SavedSearchDraft> drafts,
  ) => _write(
    (batch) => SavedSearchImportIndex(batch.rows).apply(batch, drafts),
  );

  Future<void> _updateCollections(String from, String? to) => _write((batch) {
    for (final search in batch.rows) {
      if (!search.collections.contains(from)) continue;
      batch.update(
        search.copyWith(
          collections: [
            for (final name in search.collections)
              if (name != from) name else ?to,
          ],
        ),
      );
    }
  });
}

final savedSearchCollectionsProvider = Provider<List<String>>(
  (ref) => savedSearchCollectionsOf(
    ref.watch(savedSearchesProvider).valueOrNull ?? const [],
  ),
);

List<String> savedSearchCollectionsOf(List<SavedSearch> searches) =>
    {for (final search in searches) ...search.collections}.toList()..sort();
