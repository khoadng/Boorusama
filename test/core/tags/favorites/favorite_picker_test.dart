// Package imports:
import 'package:test/test.dart';

// Project imports:
import 'package:boorusama/core/tags/favorites/types.dart';

FavoriteTag _favorite(String name, List<String>? lists, DateTime usedAt) =>
    FavoriteTag(
      name: name,
      createdAt: usedAt,
      updatedAt: usedAt,
      labels: lists,
    );

void main() {
  test(
    'lists are counted per favorite and ordered by most recent use',
    () {
      final summaries = FavoriteListSummary.fromFavorites([
        _favorite('a', ['artists', 'daily'], DateTime(2026)),
        _favorite('b', ['artists'], DateTime(2026, 3)),
        _favorite('c', ['wallpaper'], DateTime(2026, 2)),
        _favorite('d', null, DateTime(2026, 4)),
      ]);

      expect(
        summaries.map((e) => (e.name, e.count)),
        [('artists', 2), ('wallpaper', 1), ('daily', 1)],
      );
    },
  );
}
