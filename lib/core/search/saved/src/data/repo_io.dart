// Package imports:
import 'package:path/path.dart' show join;

// Project imports:
import '../../../../../foundation/database/utils.dart';
import '../../../../../foundation/filesystem.dart';
import '../../../../../foundation/loggers.dart';
import '../types/saved_search_repository.dart';
import 'repo_sqlite.dart';

const _kServiceName = 'Saved Searches';
const kSavedSearchDbName = 'saved_searches.db';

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
      throw const SavedSearchUnavailable('Could not open saved searches');
    }

    try {
      return SavedSearchRepositorySqlite(db: db)..initialize();
    } catch (error) {
      db.close();
      logger.error(
        _kServiceName,
        'Failed to initialize saved searches: $error',
      );
      rethrow;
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
