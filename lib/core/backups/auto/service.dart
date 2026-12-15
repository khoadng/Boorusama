// Package imports:
import 'package:path/path.dart' as p;

// Project imports:
import '../../../foundation/loggers.dart';
import '../types/backup_registry.dart';
import '../zip/bulk_backup_service.dart';
import '../zip/types.dart';
import 'types.dart';

class AutoBackupService {
  const AutoBackupService({
    required this.bulkBackupService,
    required this.logger,
    required this.registry,
    required this.repository,
  });

  final BulkBackupService bulkBackupService;
  final Logger logger;
  final BackupRegistry registry;
  final AutoBackupRepository repository;

  static const manifestFileName = 'auto_backup_manifest.json';
  static const backupFolderName = 'boorusama_auto_backups';

  Future<BulkExportResult> performBackup(
    AutoBackupSettings settings, {
    void Function(double progress)? onProgress,
  }) async {
    logger.verbose('AutoBackup', 'Starting auto backup');

    final backupDirPath = await _getBackupDirectoryPath(settings);

    // Get all available source IDs
    final allSources = registry.getAllSources();
    final sourceIds = allSources.map((source) => source.id).toList();

    final result = await bulkBackupService.exportToZip(
      backupDirPath,
      sourceIds,
      onProgress: onProgress != null
          ? (progressUpdate) => onProgress(progressUpdate.progress)
          : null,
    );

    if (result.success) {
      final latest = await _updateManifest(backupDirPath, result);
      await _cleanupOldBackups(backupDirPath, settings.maxBackups, latest);

      logger.verbose(
        'AutoBackup',
        'Auto backup completed: ${result.exported.length} sources exported, ${result.skipped.length} skipped',
      );

      if (result.hasFailures) {
        logger.warn(
          'AutoBackup',
          'Some sources failed: ${result.failed.join(', ')}',
        );
      }
    } else {
      logger.error('AutoBackup', 'Auto backup failed: no sources exported');
    }

    return result;
  }

  Future<String> _getBackupDirectoryPath(AutoBackupSettings settings) {
    return repository.getBackupDirectoryPath(settings.userSelectedPath);
  }

  Future<AutoBackupManifest> _loadManifest(String backupDirPath) async {
    try {
      return await repository.loadManifest(backupDirPath);
    } catch (e) {
      logger.warn('AutoBackup', 'Failed to load manifest, creating new: $e');
      return const AutoBackupManifest(backups: []);
    }
  }

  Future<void> _saveManifest(
    String backupDirPath,
    AutoBackupManifest manifest,
  ) async {
    await repository.saveManifest(backupDirPath, manifest);
  }

  Future<AutoBackupEntry> _updateManifest(
    String backupDirPath,
    BulkExportResult result,
  ) async {
    final manifest = await _loadManifest(backupDirPath);
    final fileName = p.basename(result.filePath);
    final fileSize = await repository.getFileSize(result.filePath);

    final newEntry = AutoBackupEntry(
      fileName: fileName,
      createdAt: DateTime.now(),
      fileSize: fileSize,
      complete: !result.hasFailures,
    );

    final updatedManifest = manifest.copyWith(
      backups: [...manifest.backups, newEntry],
    );

    await _saveManifest(backupDirPath, updatedManifest);
    return newEntry;
  }

  Future<void> _cleanupOldBackups(
    String backupDirPath,
    int maxBackups,
    AutoBackupEntry latest,
  ) async {
    try {
      final manifest = await _loadManifest(backupDirPath);
      final files = repository.listZipFiles(backupDirPath).toSet();
      if (!files.contains(latest.fileName)) return;

      // Keep at most one partial archive in addition to the complete set.
      // A failed source must never displace a complete backup.
      final remainingBackups = <AutoBackupEntry>[latest];
      final backupsToDelete = <AutoBackupEntry>[];
      final seen = {latest.fileName};
      for (final backup in manifest.backups.reversed) {
        if (!files.contains(backup.fileName) || !seen.add(backup.fileName)) {
          continue;
        }
        if (backup.complete &&
            (!latest.complete || remainingBackups.length < maxBackups)) {
          remainingBackups.add(backup);
        } else {
          backupsToDelete.add(backup);
        }
      }

      // Delete old backup files
      for (final backup in backupsToDelete) {
        final filePath = p.join(backupDirPath, backup.fileName);
        if (repository.fileExists(filePath)) {
          await repository.deleteFile(filePath);
          logger.verbose(
            'AutoBackup',
            'Deleted old backup: ${backup.fileName}',
          );
        }
      }

      // Update manifest with remaining backups
      final updatedManifest = manifest.copyWith(
        backups: remainingBackups.reversed.toList(),
      );
      await _saveManifest(backupDirPath, updatedManifest);
    } catch (e) {
      logger.warn('AutoBackup', 'Failed to cleanup old backups: $e');
    }
  }
}
