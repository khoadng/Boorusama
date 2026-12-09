// Project imports:
import '../../tags/favorites/types.dart';
import 'tag_search_item.dart';

extension FavoriteQueryX on List<TagSearchItem> {
  FavoriteDraft toFavoriteDraft() => switch (this) {
    [final tag] => FavoriteDraft(tag.toString(), isRaw: tag.isFreeText),
    _ => FavoriteDraft(map((e) => e.toString()).join(' '), isRaw: true),
  };
}
