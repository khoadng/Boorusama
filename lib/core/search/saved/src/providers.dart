// Package imports:
import 'package:collection/collection.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../configs/config/providers.dart';
import '../../../tags/favorites/providers.dart';
import '../../queries/providers.dart';
import '../../queries/types.dart';
import 'data/providers.dart';
import 'types/saved_search.dart';
import 'types/saved_search_repository.dart';

final savedSearchRepoProvider = FutureProvider<SavedSearchRepository>((
  ref,
) async {
  final factory = ref.watch(savedSearchRepositoryFactoryProvider);
  final repository = await factory.create();
  ref.onDispose(() => factory.dispose(repository));

  if (!await repository.isSeeded()) {
    final favorites = await (await ref.read(
      favoriteTagRepoProvider.future,
    )).getAll();
    await repository.seed(
      favorites.map(SavedSearchDraft.fromFavorite).toList(),
    );
  }

  return repository;
});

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

  Future<SavedSearchRepository> get _repo =>
      ref.read(savedSearchRepoProvider.future);

  QueryLanguage _languageFor(String booruTypeName) =>
      ref.read(queryLanguageByNameProvider(booruTypeName));

  Future<SavedSearch?> add(SavedSearchDraft draft) async {
    final repo = await _repo;
    final saved = await repo.add(draft);
    state = AsyncData(await repo.getAll());

    return saved;
  }

  Future<void> save(SavedSearch search) async {
    final repo = await _repo;
    await repo.update(search);
    state = AsyncData(await repo.getAll());
  }

  Future<void> remove(SavedSearch search) async {
    final repo = await _repo;
    await repo.remove(search.id);
    state = AsyncData(await repo.getAll());
  }

  Future<void> saveDraft(SavedSearchDraft draft) async {
    final existing = await _all();
    final language = _languageFor(draft.booruTypeName);

    await switch (existing.firstWhereOrNull(
      (e) => e.isSameAs(draft, language: language),
    )) {
      null => add(draft),
      final saved => save(
        saved.copyWith(
          name: () => draft.name ?? saved.name,
          collections: _cleanCollections(draft.collections),
        ),
      ),
    };
  }

  Future<void> addOrMerge(SavedSearchDraft draft) async {
    final existing = await _all();
    final language = _languageFor(draft.booruTypeName);
    final match = existing.firstWhereOrNull(
      (e) =>
          e.hasSearch(draft.tags, draft.options, language: language) &&
          (e.isEverywhere || e.siteUrl == draft.siteUrl),
    );

    await switch (match) {
      null => add(draft),
      final saved => save(
        saved.copyWith(
          name: () => draft.name ?? saved.name,
          collections: _cleanCollections([
            ...saved.collections,
            ...draft.collections,
          ]),
        ),
      ),
    };
  }

  Future<void> restore(SavedSearch search) =>
      add(SavedSearchDraft.fromSearch(search));

  Future<void> renameCollection(String from, String to) async {
    final name = to.trim();
    if (from.isEmpty || name.isEmpty || from == name) return;

    await _updateCollections(
      from,
      (collections) => {
        for (final collection in collections)
          if (collection == from) name else collection,
      }.toList(),
    );
  }

  Future<void> removeCollection(String collection) async {
    if (collection.isEmpty) return;

    await _updateCollections(
      collection,
      (collections) => [
        for (final e in collections)
          if (e != collection) e,
      ],
    );
  }

  Future<int> importDrafts(List<SavedSearchDraft> drafts) async {
    final repo = await _repo;
    final existing = [...await repo.getAll()];
    var changed = 0;

    for (final draft in drafts) {
      final language = _languageFor(draft.booruTypeName);
      final index = existing.indexWhere(
        (e) => e.isSameAs(draft, language: language),
      );

      if (index == -1) {
        if (await repo.add(draft) case final added?) {
          existing.add(added);
          changed++;
        }
        continue;
      }

      final saved = existing[index];
      final collections = {...saved.collections, ...draft.collections};
      if (collections.length > saved.collections.toSet().length) {
        final updated = saved.copyWith(collections: collections.toList());
        await repo.update(updated);
        existing[index] = updated;
        changed++;
      }
    }

    state = AsyncData(await repo.getAll());
    return changed;
  }

  Future<List<SavedSearch>> _all() async => (await _repo).getAll();

  Future<void> _updateCollections(
    String collection,
    List<String> Function(List<String> collections) update,
  ) async {
    final repo = await _repo;
    for (final search in await repo.getAll()) {
      if (!search.collections.contains(collection)) continue;
      await repo.update(
        search.copyWith(collections: update(search.collections)),
      );
    }
    state = AsyncData(await repo.getAll());
  }
}

List<String> _cleanCollections(List<String> collections) => {
  for (final collection in collections)
    if (collection.trim().isNotEmpty) collection.trim(),
}.toList();

final savedSearchCollectionsProvider = Provider<List<String>>(
  (ref) => savedSearchCollectionsOf(
    ref.watch(savedSearchesProvider).valueOrNull ?? const [],
  ),
);

List<String> savedSearchCollectionsOf(List<SavedSearch> searches) =>
    {for (final search in searches) ...search.collections}.toList()..sort();
