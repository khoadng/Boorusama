// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../../foundation/riverpod/riverpod.dart';
import '../types/favorite_tag.dart';
import '../types/favorite_tag_repository_factory.dart';

final favoriteTagRepositoryFactoryProvider =
    Provider<FavoriteTagRepositoryFactory>(
      (_) => throw UnimplementedError(
        'favoriteTagRepositoryFactoryProvider must be overridden',
      ),
      name: 'favoriteTagRepositoryFactoryProvider',
    );

final favoriteTagRepoProvider = FutureProvider<FavoriteTagRepository>((ref) {
  final factory = ref.watch(favoriteTagRepositoryFactoryProvider);
  return ref.manageResource(factory.create(), factory.dispose);
});
