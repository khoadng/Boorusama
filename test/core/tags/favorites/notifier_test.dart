// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:test/test.dart';

// Project imports:
import 'package:boorusama/core/cache/misc_data_store.dart';
import 'package:boorusama/core/search/selected_tags/types.dart';
import 'package:boorusama/core/tags/favorites/providers.dart';
import 'package:boorusama/core/tags/favorites/src/providers/local_providers.dart';
import 'package:boorusama/core/tags/favorites/types.dart';

import '../../../support/fakes/memory_repositories.dart';

void main() {
  late MemoryFavoriteTagRepository repository;
  late ProviderContainer container;
  late FavoriteTagsNotifier notifier;

  setUp(() async {
    repository = MemoryFavoriteTagRepository();
    container = ProviderContainer(
      overrides: [
        favoriteTagRepoProvider.overrideWith((ref) => repository),
        miscDataStoreProvider.overrideWithValue(MemoryMiscDataStore()),
      ],
    );
    addTearDown(container.dispose);
    notifier = container.read(favoriteTagsProvider.notifier);
    await notifier.load();
  });

  final saveCases = [
    (replaceLists: false, expected: ['daily', 'artists']),
    (replaceLists: true, expected: ['artists']),
  ];
  for (final c in saveCases) {
    test(
      'saving to lists creates new favorites and '
      '${c.replaceLists ? 'replaces' : 'adds to'} the lists of existing ones',
      () async {
        await notifier.add('cat', labels: ['daily']);

        await notifier.saveToLists(
          const [FavoriteDraft('cat'), FavoriteDraft('a b', isRaw: true)],
          {'artists'},
          replaceLists: c.replaceLists,
        );

        final favorites = {
          for (final f in container.read(favoriteTagsProvider)) f.name: f,
        };
        expect(favorites['cat']!.labels, c.expected);
        expect(favorites['a b']!.labels, ['artists']);
        expect(favorites['a b']!.queryType, QueryType.simple);
      },
    );
  }

  test('editing rejects a duplicate value', () async {
    await notifier.add('first');
    await notifier.add('second');
    final second = container
        .read(favoriteTagsProvider)
        .firstWhere((tag) => tag.name == 'second');

    final updated = await notifier.update(
      second.name,
      second.copyWith(name: 'first'),
    );

    expect(updated, isFalse);
    expect(container.read(favoriteTagsProvider).map((tag) => tag.name), [
      'first',
      'second',
    ]);
  });

  test('undo restores the exact deleted favorite', () async {
    final original = FavoriteTag(
      name: 'archived',
      createdAt: DateTime.utc(2020),
      updatedAt: DateTime.utc(2021),
      labels: const ['daily'],
      queryType: QueryType.simple,
    );
    await repository.restore(original);
    await notifier.load();

    final deleted = await notifier.remove(original.name);
    final restored = await notifier.restore(deleted!);

    expect(restored, isTrue);
    expect(await repository.getFirst(original.name), original);
  });

  test('selected label resets when that label no longer exists', () async {
    final selection = container.listen(
      selectedFavoriteTagLabelProvider,
      (_, _) {},
      fireImmediately: true,
    );
    addTearDown(selection.close);
    await notifier.add('first', labels: ['daily']);
    await container
        .read(selectedFavoriteTagLabelProvider.notifier)
        .select('daily');

    await notifier.renameLabel('daily', 'archive');

    expect(container.read(selectedFavoriteTagLabelProvider), isEmpty);
  });

  test(
    'renaming a label updates every favorite and de-duplicates labels',
    () async {
      await notifier.add('first', labels: ['daily', 'wallpapers']);
      await notifier.add('second', labels: ['daily']);

      await notifier.renameLabel('daily', 'wallpapers');

      final tags = container.read(favoriteTagsProvider);
      expect(tags[0].labels, ['wallpapers']);
      expect(tags[1].labels, ['wallpapers']);
    },
  );

  test('merging and removing labels never deletes favorites', () async {
    await notifier.add('first', labels: ['daily']);
    await notifier.add('second', labels: ['reference']);

    await notifier.mergeLabel('daily', 'reference');
    await notifier.removeLabelFromAll('reference');

    final tags = container.read(favoriteTagsProvider);
    expect(tags, hasLength(2));
    expect(tags.every((tag) => tag.labels == null), isTrue);
  });
}
