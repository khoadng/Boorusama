// Project imports:
import '../../../../search/queries/types.dart';
import '../../../../search/saved/types.dart';
import 'favorite_tags_sort_type.dart';

enum FavoriteSiteFilter {
  thisSite,
  allSites,
}

List<SavedSearch> filterFavorites(
  List<SavedSearch> searches, {
  required String collection,
  required String query,
  required FavoriteTagsSortType sortType,
  QueryLanguage Function(SavedSearch search)? languageOf,
}) {
  final normalizedQuery = query.toLowerCase();

  String titleOf(SavedSearch search) => languageOf != null
      ? search.displayTitle(languageOf(search))
      : search.title;

  String queryOf(SavedSearch search) => languageOf != null
      ? search.formatQuery(languageOf(search))
      : search.query;

  bool matchesQuery(SavedSearch search) =>
      normalizedQuery.isEmpty ||
      titleOf(search).toLowerCase().contains(normalizedQuery) ||
      queryOf(search).toLowerCase().contains(normalizedQuery) ||
      search.collections.any(
        (e) => e.toLowerCase().contains(normalizedQuery),
      );

  return [
    for (final search in searches)
      if ((collection.isEmpty || search.collections.contains(collection)) &&
          matchesQuery(search))
        search,
  ]..sort(
    (a, b) => switch (sortType) {
      FavoriteTagsSortType.recentlyAdded => b.createdAt.compareTo(a.createdAt),
      FavoriteTagsSortType.recentlyUpdated => b.updatedAt.compareTo(
        a.updatedAt,
      ),
      FavoriteTagsSortType.nameAZ => titleOf(a).compareTo(titleOf(b)),
      FavoriteTagsSortType.nameZA => titleOf(b).compareTo(titleOf(a)),
    },
  );
}
