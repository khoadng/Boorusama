// Dart imports:
import 'dart:convert';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';

// Project imports:
import 'package:boorusama/core/blacklists/providers.dart';
import 'package:boorusama/core/bulk_downloads/src/data/repo_sqlite.dart';
import 'package:boorusama/core/bulk_downloads/src/providers/bulk_download_notifier.dart';
import 'package:boorusama/core/bulk_downloads/src/types/download_session.dart';
import 'package:boorusama/core/downloads/downloader/types.dart';
import 'package:boorusama/core/downloads/filename/types.dart';
import 'package:boorusama/core/downloads/sidecar/serialization.dart';
import 'package:boorusama/core/downloads/sidecar/types.dart';

import '../../common.dart';
import 'common.dart';

const _md5 = '0123456789abcdef0123456789abcdef';
const _original = 'https://cdn.example.org/video.WEBM?token=secret';
const _stream = 'https://cdn.example.org/stream?id=42';
const _preview = 'https://cdn.example.org/preview.thumbnail';

class _Transfers extends DummyDownloadService {
  _Transfers({this.skipOriginal = false, this.suspendBeforeLastSkip});

  final bool skipOriginal;
  final Future<void> Function(String sessionId)? suspendBeforeLastSkip;
  final requests = <DownloadOptions>[];

  @override
  Future<DownloadResult> download(DownloadOptions options) async {
    requests.add(options);
    final info = DownloadTaskInfo(path: options.filename, id: options.url);
    if (suspendBeforeLastSkip case final suspend?
        when options.url == _preview) {
      await suspend(options.metadata!.group!);
      return DownloadSkipped(info);
    }
    if (skipOriginal && options.url == _original) return DownloadSkipped(info);
    return DownloadCompleted(info, source: DownloadCompletionSource.cache);
  }
}

void main() {
  late DownloadRepositorySqlite repository;
  late BulkDownloadNotifier notifier;
  late ProviderContainer container;
  late Set<String> blacklist;
  setUp(() {
    blacklist = {};
    final db = sqlite3.openInMemory();
    addTearDown(db.close);
    repository = DownloadRepositorySqlite(db)..initialize();
    container = createBulkDownloadContainer(
      readBlacklist: () => blacklist,
      downloadRepository: repository,
      booruBuilder: MockBooruBuilder(),
      posts: [
        DummyPost(
          id: 1,
          tags: {'blocked'},
          videoUrl: _stream,
          originalImageUrl: _original,
          format: 'webm',
          isVideo: true,
          md5: _md5.toUpperCase(),
          fileSize: 123,
        ),
        DummyPost(
          id: 2,
          thumbnailImageUrl: _preview,
          format: 'webm',
          isVideo: true,
          md5: _md5,
          fileSize: 456,
        ),
      ],
    );
    notifier = container.read(bulkDownloadProvider.notifier);
  });

  Future<void> run(_Transfers transfers, {String quality = 'original'}) async {
    final task = await repository.createTask(
      DownloadTestConstants.defaultOptions.copyWith(
        quality: () => quality,
        sidecarFormat: () => SidecarFormat.json,
      ),
    );
    await notifier.downloadFromTask(
      task,
      downloadConfigs: DownloadTestConstants.defaultConfigs.copyWith(
        downloader: transfers,
        fileNameBuilder: DownloadFileNameBuilder(
          tokenHandlers: const [],
          sampleData: const [],
          defaultFileNameFormat: '{id}.{extension}',
          // A user can hardcode an unrelated extension in their template.
          defaultBulkDownloadFileNameFormat: '{id}.mp4',
        ),
      ),
    );
  }

  test('a new run respects blacklist changes on the same profile', () async {
    final transfers = _Transfers();
    await run(transfers);
    expect(transfers.requests.map((r) => r.url), [_original, _preview]);

    blacklist = {'blocked'};
    container.invalidate(blacklistTagsProvider);
    transfers.requests.clear();
    await run(transfers);
    expect(transfers.requests.map((r) => r.url), [_preview]);
  });

  test('extensionless video retains its media type through SQLite', () async {
    final transfers = _Transfers();
    await run(transfers, quality: 'sample');
    expect(transfers.requests.map((r) => r.url), [_stream, _preview]);
    expect(transfers.requests.first.metadata?.isVideo, isTrue);
    expect(transfers.requests.last.metadata?.isVideo, isFalse);
  });

  test(
    'bulk dispatch uses the selected media after a database round trip',
    () async {
      final transfers = _Transfers();
      await run(transfers);
      expect(transfers.requests.map((r) => r.url), [_original, _preview]);
      final original = transfers.requests.first;
      expect(original.metadata?.isVideo, isTrue);
      expect(original.metadata?.siteUrl, booruConfig.url);
      expect(original.metadata?.fileSize, 123);
      final encoded = encodeMetadataJson(original.sidecar!, original.filename);
      expect(encoded, isNot(contains('secret')));
      expect(jsonDecode(encoded)['media'], {
        'filename': '1.mp4',
        'quality': 'original',
        'source_hash': {'algorithm': 'md5', 'value': _md5},
      });
      final preview = transfers.requests.last;
      expect(preview.metadata?.isVideo, isFalse);
      expect(preview.metadata?.fileSize, isNull);
      expect(preview.sidecar?.quality, 'preview');
      expect(preview.sidecar?.sourceHash, isNull);
      final stats = (await repository.getCompletedSessions()).single.stats;
      expect(stats.extensionCounts, {'.webm': 1});
      expect(stats.totalSize, 123);
      expect(stats.totalItems, 2);
    },
  );

  test(
    'a late skip is excluded from the completed file count and size',
    () async {
      final transfers = _Transfers(skipOriginal: true);
      await run(transfers);
      expect(transfers.requests, hasLength(2));
      final stats = (await repository.getCompletedSessions()).single.stats;
      expect(stats.totalItems, 1);
      expect(stats.totalSize, 0);
      expect(stats.extensionCounts, isEmpty);
    },
  );

  for (final skipOriginal in [true, false]) {
    final status = skipOriginal
        ? DownloadSessionStatus.allSkipped
        : DownloadSessionStatus.completed;
    test('resuming during the last skip finalizes as ${status.name}', () async {
      final transfers = _Transfers(
        skipOriginal: skipOriginal,
        suspendBeforeLastSkip: notifier.suspendSession,
      );
      await run(transfers);
      final session = (await repository.getActiveSessions()).single;
      expect(session.session.status, DownloadSessionStatus.suspended);
      await notifier.resumeSuspendedSession(
        session.id,
        downloadConfigs: DownloadTestConstants.defaultConfigs.copyWith(
          downloader: transfers,
        ),
      );
      expect((await repository.getSession(session.id))?.status, status);
      expect(transfers.requests, hasLength(2));
    });
  }
}
