// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';

// Project imports:
import '../types/saved_search_repository.dart';

export 'repo_io.dart' if (dart.library.js_interop) 'repo_web.dart';

final savedSearchRepositoryFactoryProvider =
    Provider<SavedSearchRepositoryFactory>(
      (_) => throw UnimplementedError(
        'savedSearchRepositoryFactoryProvider must be overridden',
      ),
      name: 'savedSearchRepositoryFactoryProvider',
    );
