// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../cache/misc_data_store.dart';
import '../../../../search/saved/providers.dart';
import '../types/favorite_search_filter.dart';
import '../types/favorite_tag_group_type.dart';
import '../types/favorite_tags_sort_type.dart';

final selectedFavoriteTagQueryProvider = StateProvider.autoDispose<String>((
  ref,
) {
  return '';
});

final selectedFavoriteTagsSortTypeProvider =
    AutoDisposeNotifierProvider<
      RememberedOptionNotifier<FavoriteTagsSortType>,
      FavoriteTagsSortType
    >(
      () => RememberedOptionNotifier(
        key: 'favorite_tags_sort',
        values: FavoriteTagsSortType.values,
        fallback: FavoriteTagsSortType.recentlyAdded,
      ),
    );

final selectedFavoriteSiteFilterProvider =
    AutoDisposeNotifierProvider<
      RememberedOptionNotifier<FavoriteSiteFilter>,
      FavoriteSiteFilter
    >(
      () => RememberedOptionNotifier(
        key: 'favorite_searches_site',
        values: FavoriteSiteFilter.values,
        fallback: FavoriteSiteFilter.thisSite,
      ),
    );

final selectedFavoriteTagGroupTypeProvider =
    AutoDisposeNotifierProvider<
      RememberedOptionNotifier<FavoriteTagGroupType>,
      FavoriteTagGroupType
    >(
      () => RememberedOptionNotifier(
        key: 'favorite_tags_group',
        values: FavoriteTagGroupType.values,
        fallback: FavoriteTagGroupType.none,
      ),
    );

final selectedFavoriteTagLabelProvider =
    AutoDisposeNotifierProvider<SelectedFavoriteTagLabelNotifier, String>(
      SelectedFavoriteTagLabelNotifier.new,
    );

class RememberedOptionNotifier<T extends Enum> extends AutoDisposeNotifier<T> {
  RememberedOptionNotifier({
    required this.key,
    required this.values,
    required this.fallback,
  });

  final String key;
  final List<T> values;
  final T fallback;

  @override
  T build() =>
      values.asNameMap()[ref.watch(miscDataStoreProvider).get(key)] ?? fallback;

  Future<void> select(T value) async {
    state = value;
    await ref.read(miscDataStoreProvider).put(key, value.name);
  }
}

const _kLabelKey = 'favorite_tags_collection';

class SelectedFavoriteTagLabelNotifier extends AutoDisposeNotifier<String> {
  @override
  String build() {
    final labels = ref.watch(savedSearchCollectionsProvider);
    return switch (ref.read(miscDataStoreProvider).get(_kLabelKey)) {
      final label? when labels.contains(label) => label,
      _ => '',
    };
  }

  Future<void> select(String label) async {
    state = label;
    await ref.read(miscDataStoreProvider).put(_kLabelKey, label);
  }
}
