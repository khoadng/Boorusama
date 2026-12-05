// Package imports:
import 'package:equatable/equatable.dart';

// Project imports:
import '../data/user_metatag_repository_hive.dart';

class UserMetatagStore extends Equatable {
  const UserMetatagStore({
    required this.boxName,
    required this.defaults,
  });

  final String boxName;
  final List<String> defaults;

  @override
  List<Object?> get props => [boxName, defaults];
}

abstract interface class UserMetatagRepositoryFactory {
  Future<UserMetatagRepository> create(UserMetatagStore store);

  Future<void> dispose(UserMetatagRepository repository);
}
