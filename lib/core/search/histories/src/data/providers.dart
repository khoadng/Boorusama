// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../../../../../foundation/riverpod/riverpod.dart';
import '../types/search_history_repository.dart';
import '../types/search_history_repository_factory.dart';

export 'repo_io.dart' if (dart.library.js_interop) 'repo_web.dart';

final searchHistoryRepositoryFactoryProvider =
    Provider<SearchHistoryRepositoryFactory>(
      (_) => throw UnimplementedError(
        'searchHistoryRepositoryFactoryProvider must be overridden',
      ),
      name: 'searchHistoryRepositoryFactoryProvider',
    );

final searchHistoryRepoProvider = FutureProvider<SearchHistoryRepository>(
  (ref) {
    final factory = ref.watch(searchHistoryRepositoryFactoryProvider);
    return ref.manageResource(factory.create(), factory.dispose);
  },
);
