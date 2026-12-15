// Dart imports:
import 'dart:io';

// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

// Project imports:
import 'package:boorusama/core/backups/auto/repo_io.dart';
import 'package:boorusama/core/backups/auto/service.dart';
import 'package:boorusama/core/backups/auto/types.dart';
import 'package:boorusama/core/backups/types/backup_registry.dart';
import 'package:boorusama/core/backups/zip/bulk_backup_service.dart';
import 'package:boorusama/core/backups/zip/types.dart';
import 'package:boorusama/core/debug/data.dart';
import 'package:boorusama/foundation/filesystem.dart';

class _TempStorage extends IoFileSystem {
  const _TempStorage(this.path);

  final String path;

  @override
  Future<String> getDownloadPath() async => path;
}

class _Exporter extends Fake implements BulkBackupService {
  var partial = false;
  var sequence = 0;

  @override
  Future<BulkExportResult> exportToZip(
    String directoryPath,
    List<String> sourceIds, {
    void Function(ZipProgressUpdate)? onProgress,
  }) async {
    final archive = File(p.join(directoryPath, '${++sequence}.zip'));
    await archive.writeAsString(partial ? 'partial' : 'complete');
    return BulkExportResult(
      success: true,
      exported: ['settings', if (!partial) 'favorite_tags'],
      failed: [if (partial) 'favorite_tags'],
      skipped: const [],
      filePath: archive.path,
    );
  }
}

void main() {
  test('partial backups cannot rotate out the last complete backups', () async {
    final directory = Directory.systemTemp.createTempSync('backup-retention-');
    addTearDown(() => directory.deleteSync(recursive: true));
    final repo = AutoBackupRepositoryIo(_TempStorage(directory.path));
    final exporter = _Exporter();
    final service = AutoBackupService(
      bulkBackupService: exporter,
      logger: AppLogger(),
      registry: BackupRegistry(),
      repository: repo,
    );
    final path = await repo.getBackupDirectoryPath(null);
    const settings = AutoBackupSettings(maxBackups: 2);
    await service.performBackup(settings);
    await service.performBackup(settings);
    exporter.partial = true;
    await service.performBackup(settings);
    await service.performBackup(settings);
    expect(
      repo.listZipFiles(path),
      unorderedEquals(['1.zip', '2.zip', '4.zip']),
    );
    final manifest = await repo.loadManifest(path);
    expect(manifest.backups.map((b) => b.complete), [true, true, false]);
    exporter.partial = false;
    await service.performBackup(settings);
    expect(repo.listZipFiles(path), unorderedEquals(['2.zip', '5.zip']));
    await service.performBackup(const AutoBackupSettings(maxBackups: 0));
    expect(repo.listZipFiles(path), ['6.zip']);
  });
}
