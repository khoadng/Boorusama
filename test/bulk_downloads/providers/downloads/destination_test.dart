// Dart imports:
import 'dart:io';

// Flutter imports:
import 'package:flutter/foundation.dart';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:sqlite3/sqlite3.dart';

// Project imports:
import 'package:boorusama/core/bulk_downloads/src/data/filesystem_io.dart';
import 'package:boorusama/core/bulk_downloads/src/data/repo_sqlite.dart';
import 'package:boorusama/core/bulk_downloads/src/providers/bulk_download_notifier.dart';
import 'package:boorusama/core/bulk_downloads/src/providers/dry_run.dart';
import 'package:boorusama/core/bulk_downloads/src/providers/dry_run_state.dart';
import 'package:boorusama/core/bulk_downloads/src/types/download_session.dart';
import 'package:boorusama/core/downloads/background/downloader.dart';
import 'package:boorusama/core/downloads/filename/types.dart';
import 'package:boorusama/core/downloads/sidecar/data.dart';
import 'package:boorusama/core/downloads/sidecar/types.dart';
import 'package:boorusama/foundation/filesystem.dart';

import 'common.dart';

void main() {
  test(
    'bulk downloads skip sanitized files present before or after planning',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final root = await Directory.systemTemp.createTemp('bulk-destination-');
      addTearDown(() => root.delete(recursive: true));
      final db = sqlite3.openInMemory();
      addTearDown(db.close);
      final repository = DownloadRepositorySqlite(db)..initialize();
      final container = createBulkDownloadContainer(
        downloadRepository: repository,
        booruBuilder: MockBooruBuilder(),
      );
      final notifier = container.read(bulkDownloadProvider.notifier);
      const fs = IoFileSystem();
      final store = SidecarStore(
        directory: p.join(root.path, 'sidecars'),
        fs: fs,
      );
      final configs = DownloadTestConstants.defaultConfigs.copyWith(
        fileNameBuilder: DownloadFileNameBuilder(
          tokenHandlers: const [],
          sampleData: const [],
          defaultFileNameFormat: '{id}.jpg',
          defaultBulkDownloadFileNameFormat: 'image/{id}.jpg',
        ),
        existChecker: const FileSystemDownloadExistChecker(fs),
        downloader: BackgroundDownloader(
          fs: fs,
          sidecarStore: Future.value(store),
        ),
      );
      final posts = DownloadTestConstants.posts;
      for (final post in posts.skip(1)) {
        await File(p.join(root.path, 'image_${post.id}.jpg'))
            .writeAsString('existing');
      }
      final lateFile = File(p.join(root.path, 'image_${posts.first.id}.jpg'));
      await notifier.queueDownloadLater(
        DownloadTestConstants.defaultOptions.copyWith(
          path: root.path,
          sidecarFormat: () => SidecarFormat.tags,
        ),
        downloadConfigs: configs,
      );
      final session = (await repository.getActiveSessions()).single;
      final plan = dryRunNotifierProvider(session.id);
      container.listen(plan, (_, next) {
        if (next.valueOrNull?.status is DryRunStatusCompleted) {
          lateFile.writeAsStringSync('arrived after planning');
        }
      });
      await notifier.startPendingSession(session.id, downloadConfigs: configs);

      final records = (await container.read(plan.future)).allRecords;
      expect(records.map((r) => r.fileName), [p.basename(lateFile.path)]);
      final finished = await repository.getSession(session.id);
      expect(
        finished?.status,
        DownloadSessionStatus.allSkipped,
        reason: finished?.error,
      );
      expect(await lateFile.readAsString(), 'arrived after planning');
      expect(File('${lateFile.path}.txt').existsSync(), isFalse);
      expect(Directory(store.directory).existsSync(), isFalse);
      expect((await repository.getActiveSessions()).single.stats.totalItems, 0);
      expect(await repository.getCompletedSessions(), isEmpty);
    },
  );
}
