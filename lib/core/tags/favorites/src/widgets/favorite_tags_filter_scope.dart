// Package imports:
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../search/saved/providers.dart';
import '../../../../search/saved/types.dart';
import '../types/favorite_search_filter.dart';
import '../types/favorite_tags_sort_type.dart';

class FavoriteTagsFilterScope extends StatelessWidget {
  const FavoriteTagsFilterScope({
    required this.searches,
    required this.builder,
    super.key,
    this.initialValue,
    this.filterQuery,
    this.sortType,
  });

  final List<SavedSearch> searches;
  final String? initialValue;
  final String? filterQuery;
  final FavoriteTagsSortType? sortType;

  final Widget Function(
    BuildContext context,
    List<SavedSearch> searches,
    List<String> labels,
    String selectedLabel,
  )
  builder;

  @override
  Widget build(BuildContext context) {
    final labels = savedSearchCollectionsOf(searches);
    final selected = switch (initialValue) {
      final label? when labels.contains(label) => label,
      _ => '',
    };

    return builder(
      context,
      filterFavorites(
        searches,
        collection: selected,
        query: filterQuery ?? '',
        sortType: sortType ?? FavoriteTagsSortType.recentlyAdded,
      ),
      labels,
      selected,
    );
  }
}
