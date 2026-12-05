// Package imports:
import 'package:hive_ce/hive.dart';

// Project imports:
import '../types/user_metatag_repository_factory.dart';
import 'user_metatag_repository_hive.dart';

final class HiveUserMetatagRepositoryFactory
    implements UserMetatagRepositoryFactory {
  const HiveUserMetatagRepositoryFactory();

  @override
  Future<UserMetatagRepository> create(UserMetatagStore store) async {
    final box = await Hive.openBox<String>(store.boxName);
    if (box.isEmpty) {
      for (final tag in store.defaults) {
        await box.put(tag, tag);
      }
    }
    return UserMetatagRepository(box: box);
  }

  @override
  Future<void> dispose(UserMetatagRepository repository) =>
      repository.box.close();
}
