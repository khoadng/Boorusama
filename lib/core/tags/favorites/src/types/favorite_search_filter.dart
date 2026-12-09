// Project imports:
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
}) {
  final normalizedQuery = query.toLowerCase();

  bool matchesQuery(SavedSearch search) =>
      normalizedQuery.isEmpty ||
      search.title.toLowerCase().contains(normalizedQuery) ||
      search.query.toLowerCase().contains(normalizedQuery) ||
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
      FavoriteTagsSortType.nameAZ => a.title.compareTo(b.title),
      FavoriteTagsSortType.nameZA => b.title.compareTo(a.title),
    },
  );
}
