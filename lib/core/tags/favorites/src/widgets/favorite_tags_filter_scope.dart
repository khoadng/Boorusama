// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../search/queries/providers.dart';
import '../../../../search/saved/providers.dart';
import '../../../../search/saved/types.dart';
import '../types/favorite_search_filter.dart';
import '../types/favorite_tags_sort_type.dart';

class FavoriteTagsFilterScope extends ConsumerWidget {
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
  Widget build(BuildContext context, WidgetRef ref) {
    final languages = {
      for (final name in {for (final s in searches) s.booruTypeName})
        name: ref.watch(queryLanguageByNameProvider(name)),
    };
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
        languageOf: (search) => languages[search.booruTypeName]!,
      ),
      labels,
      selected,
    );
  }
}
