// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../foundation/filesystem.dart';
import '../../bulk_downloads/providers.dart';
import '../widgets/backup_restore_tile.dart';
import 'sqlite_source.dart';

class DownloadsBackupSource extends SqliteBackupSource {
  DownloadsBackupSource(Ref ref)
    : super(
        id: 'downloads',
        priority: 4,
        ref: ref,
        dbPathGetter: () => getDownloadsDbPath(ref.read(appFileSystemProvider)),
        dbFileName: kDownloadDbName,
        onImportComplete: () =>
            ref.invalidate(internalDownloadRepositoryProvider),
      );

  @override
  String get displayName => 'Downloads';

  @override
  Widget buildTile(BuildContext context) {
    return DefaultBackupTile(
      source: this,
      title: 'Bulk downloads',
      icon: KurumiIcons.archive.data,
      fileExtensions: const ['db'],
      forceAnyFileType: true,
    );
  }
}
