// Package imports:
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:kurumi/material.dart';
import 'package:path/path.dart' as p;
import 'package:shelf/shelf.dart' as shelf;

// Project imports:
import '../../../foundation/filesystem.dart';
import '../preparation/version_checking.dart';
import '../types/backup_data_source.dart';
import '../utils/backup_utils.dart';
import '../utils/db_transfer.dart';

abstract class SqliteBackupSource implements BackupDataSource {
  SqliteBackupSource({
    required this.id,
    required this.priority,
    required this.ref,
    required this.dbPathGetter,
    required this.dbFileName,
    required this.onImportComplete,
  });

  @override
  final String id;

  @override
  final int priority;

  final Ref ref;
  final Future<String> Function() dbPathGetter;
  final String dbFileName;
  final void Function() onImportComplete;

  @override
  BackupCapabilities get capabilities => BackupCapabilities(
    server: ServerCapability(
      export: _serveDatabase,
      prepareImport: _prepareServerImport,
    ),
    file: FileCapability(
      export: _exportToFile,
      prepareImport: _prepareFileImport,
    ),
    // No clipboard support for binary files
  );

  Future<shelf.Response> _serveDatabase(shelf.Request request) async {
    final dbPath = await dbPathGetter();
    final fs = ref.read(appFileSystemProvider);
    return createDbStreamResponse(
      fs: fs,
      filePath: dbPath,
      fileName: dbFileName,
    );
  }

  Future<ImportPreparation> _prepareServerImport(
    String serverUrl,
    BuildContext? uiContext,
  ) async {
    return ImportPreparation(
      versionCheck: const VersionCheckInfo(
        result: VersionCheckResult.compatible,
        currentVersion: null,
        importVersion: null,
      ),
      executeImport: () => _executeServerImport(serverUrl),
    );
  }

  Future<void> _executeServerImport(String serverUrl) async {
    final dbPath = await dbPathGetter();
    final fs = ref.read(appFileSystemProvider);
    final dio = Dio(BaseOptions(baseUrl: serverUrl));
    try {
      await downloadAndReplaceDb(
        fs: fs,
        dio: dio,
        url: '/$id',
        filePath: dbPath,
      );
    } finally {
      dio.close(force: true);
    }

    onImportComplete();
  }

  Future<void> _exportToFile(String directoryPath) async {
    await BackupUtils.ensureStoragePermissions(ref);

    final dbPath = await dbPathGetter();
    final fs = ref.read(appFileSystemProvider);

    if (!fs.fileExistsSync(dbPath)) {
      return;
    }

    final timestamp = DateFormat('yyyy.MM.dd.HH.mm.ss').format(DateTime.now());
    final fileName = 'boorusama_${id}_$timestamp.db';
    final destinationPath = p.join(directoryPath, fileName);

    await fs.copyFile(dbPath, destinationPath);
  }

  Future<ImportPreparation> _prepareFileImport(
    String filePath,
    BuildContext? uiContext,
  ) async {
    // Validate SQLite header
    final fs = ref.read(appFileSystemProvider);
    final bytes = await fs.openRead(filePath, start: 0, end: 16).first;
    final header = bytes.take(16).toList();

    if (!_isSQLiteFile(header)) {
      throw Exception(
        'Invalid SQLite file: $filePath',
      );
    }

    return ImportPreparation(
      versionCheck: const VersionCheckInfo(
        result: VersionCheckResult.compatible,
        currentVersion: null,
        importVersion: null,
      ),
      executeImport: () => _executeFileImport(filePath),
    );
  }

  Future<void> _executeFileImport(String sourcePath) async {
    await BackupUtils.ensureStoragePermissions(ref);

    final dbPath = await dbPathGetter();

    final fs = ref.read(appFileSystemProvider);
    await BackupUtils.replaceFile(fs, sourcePath, dbPath);
    onImportComplete();
  }

  // SQLite files start with "SQLite format 3\0"
  bool _isSQLiteFile(List<int> header) {
    const sqliteHeader = [
      0x53,
      0x51,
      0x4C,
      0x69,
      0x74,
      0x65,
      0x20,
      0x66,
      0x6F,
      0x72,
      0x6D,
      0x61,
      0x74,
      0x20,
      0x33,
      0x00,
    ];
    if (header.length < 16) return false;
    for (var i = 0; i < 16; i++) {
      if (header[i] != sqliteHeader[i]) return false;
    }
    return true;
  }
}
