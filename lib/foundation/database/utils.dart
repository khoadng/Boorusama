// Package imports:
import 'package:path/path.dart' show join;
import 'package:sqlite3/sqlite3.dart';

// Project imports:
import '../filesystem.dart';
import '../loggers/logger.dart';

mixin DatabaseUtilsMixin {
  Database get db;

  T transaction<T>(T Function() action, {bool immediate = false}) {
    db.execute(immediate ? 'BEGIN IMMEDIATE' : 'BEGIN TRANSACTION');
    try {
      final result = action();
      db.execute('COMMIT');
      return result;
    } catch (e) {
      if (!db.autocommit) db.execute('ROLLBACK');
      rethrow;
    }
  }
}

Future<Database?> createDb({
  required AppFileSystem fs,
  required String folderPath,
  required String name,
  Logger? logger,
}) async {
  try {
    await fs.createDirectory(folderPath, recursive: true);

    return sqlite3.open(join(folderPath, name));
  } on Exception catch (e) {
    logger?.error(
      name,
      'Failed to initialize SQLite database: $e',
    );
    return null;
  }
}
