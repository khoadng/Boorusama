// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' show join;

// Project imports:
import '../../../../../foundation/database/utils.dart';
import '../../../../../foundation/filesystem.dart';
import '../../../../../foundation/loggers.dart';
import '../types/saved_search_repository.dart';
import 'repo_empty.dart';
import 'repo_sqlite.dart';

const _kServiceName = 'Saved Searches';
const kSavedSearchDbName = 'saved_searches.db';

final savedSearchRepositoryFactoryProvider =
    Provider<SavedSearchRepositoryFactory>(
      (_) => throw UnimplementedError(
        'savedSearchRepositoryFactoryProvider must be overridden',
      ),
      name: 'savedSearchRepositoryFactoryProvider',
    );

final class SqliteSavedSearchRepositoryFactory
    implements SavedSearchRepositoryFactory {
  const SqliteSavedSearchRepositoryFactory({
    required this.fileSystem,
    required this.logger,
  });

  final AppFileSystem fileSystem;
  final Logger logger;

  @override
  Future<SavedSearchRepository> create() async {
    final db = await createDb(
      fs: fileSystem,
      folderPath: await getSavedSearchDbFolderPath(fileSystem),
      name: kSavedSearchDbName,
      logger: logger,
    );

    if (db == null) {
      logger.warn(_kServiceName, 'Fallback to empty saved search repository');
      return EmptySavedSearchRepository();
    }

    try {
      return SavedSearchRepositorySqlite(db: db)..initialize();
    } on Exception catch (e) {
      logger
        ..error(
          _kServiceName,
          'Failed to initialize SQLite database for saved searches: $e',
        )
        ..warn(_kServiceName, 'Fallback to empty saved search repository');

      db.close();
      return EmptySavedSearchRepository();
    }
  }

  @override
  Future<void> dispose(SavedSearchRepository repository) async {
    if (repository case final SavedSearchRepositorySqlite sqliteRepository) {
      sqliteRepository.close();
    }
  }
}

SavedSearchRepositoryFactory createProductionSavedSearchRepositoryFactory({
  required AppFileSystem fileSystem,
  required Logger logger,
}) => SqliteSavedSearchRepositoryFactory(
  fileSystem: fileSystem,
  logger: logger,
);

Future<String> getSavedSearchDbFolderPath(AppFileSystem fs) async =>
    join(await fs.getAppStoragePath(), 'data');

Future<String> getSavedSearchDbPath(AppFileSystem fs) async =>
    join(await getSavedSearchDbFolderPath(fs), kSavedSearchDbName);
