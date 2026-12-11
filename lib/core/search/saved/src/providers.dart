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

  Future<SavedSearchRepository> get _repo async {
    await future;
    return ref.read(savedSearchRepoProvider.future);
  }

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
    final existing = await repo.getAll();
    final duplicates = [
      for (final e in existing)
        if (e.id != search.id &&
            e.hasSearch(
              search.tags,
              search.options,
              language: _languageFor(
                search.booruTypeName.isNotEmpty
                    ? search.booruTypeName
                    : e.booruTypeName,
              ),
            ) &&
            (e.siteUrl == search.siteUrl ||
                e.isEverywhere ||
                search.isEverywhere))
          e,
    ];

    if (duplicates.isEmpty) {
      await repo.update(search);
    } else {
      final target = duplicates.first;
      final merged = target.copyWith(
        name: () =>
            search.name ?? duplicates.map((e) => e.name).nonNulls.firstOrNull,
        siteUrl: search.isEverywhere || duplicates.any((e) => e.isEverywhere)
            ? ''
            : target.siteUrl,
        booruTypeName: target.booruTypeName.isNotEmpty
            ? target.booruTypeName
            : search.booruTypeName,
        collections: _cleanCollections([
          for (final e in duplicates) ...e.collections,
          ...search.collections,
        ]),
      );
      await repo.update(merged);
      await repo.remove(search.id);
      for (final extra in duplicates.skip(1)) {
        await repo.remove(extra.id);
      }
    }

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

  Future<void> restore(SavedSearch search) async {
    final repo = await _repo;
    final draft = SavedSearchDraft.fromSearch(search);
    final existing = await repo.getAll();
    final language = _languageFor(draft.booruTypeName);

    if (existing.any((e) => e.isSameAs(draft, language: language))) return;

    await repo.add(draft);
    state = AsyncData(await repo.getAll());
  }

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
      final matches = [
        for (var i = 0; i < existing.length; i++)
          if (existing[i].matchesOnSite(
            draft,
            language: _languageFor(
              draft.booruTypeName.isNotEmpty
                  ? draft.booruTypeName
                  : existing[i].booruTypeName,
            ),
          ))
            i,
      ];

      if (matches.isEmpty) {
        if (await repo.add(draft) case final added?) {
          existing.add(added);
          changed++;
        }
        continue;
      }

      var updatedAny = false;
      for (final index in matches) {
        final saved = existing[index];
        final collections = {...saved.collections, ...draft.collections};
        if (collections.length > saved.collections.toSet().length) {
          final updated = saved.copyWith(collections: collections.toList());
          await repo.update(updated);
          existing[index] = updated;
          updatedAny = true;
        }
      }
      if (updatedAny) changed++;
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
