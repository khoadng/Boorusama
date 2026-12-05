// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../data/user_metatag_repository_factory_hive.dart';
import '../data/user_metatag_repository_hive.dart';
import '../types/user_metatag_repository_factory.dart';

final userMetatagRepositoryFactoryProvider =
    Provider<UserMetatagRepositoryFactory>(
      (_) => const HiveUserMetatagRepositoryFactory(),
    );

final userMetatagRepoProvider =
    FutureProvider.family<UserMetatagRepository, UserMetatagStore>(
      (ref, store) async {
        final factory = ref.watch(userMetatagRepositoryFactoryProvider);
        final repository = await factory.create(store);
        ref.onDispose(() => factory.dispose(repository));
        return repository;
      },
    );

final userMetatagsProvider =
    AsyncNotifierProvider.family<
      UserMetatagsNotifier,
      List<String>,
      UserMetatagStore
    >(
      UserMetatagsNotifier.new,
    );

class UserMetatagsNotifier
    extends FamilyAsyncNotifier<List<String>, UserMetatagStore> {
  @override
  Future<List<String>> build(UserMetatagStore arg) async {
    final repo = await _repo;
    return repo.getAll();
  }

  Future<UserMetatagRepository> get _repo =>
      ref.watch(userMetatagRepoProvider(arg).future);

  Future<void> add(String tag) async {
    final repo = await _repo;
    await repo.put(tag);
    state = AsyncValue.data(repo.getAll());
  }

  Future<void> delete(String tag) async {
    final repo = await _repo;
    await repo.delete(tag);
    state = AsyncValue.data(repo.getAll());
  }
}
