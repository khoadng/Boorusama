// Dart imports:
import 'dart:io';

// Flutter imports:
import 'package:flutter/foundation.dart';

// Package imports:
import 'package:background_downloader/background_downloader.dart';
import 'package:cache_manager/cache_manager.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:path/path.dart' as p;

// Project imports:
import 'package:boorusama/core/downloads/background/downloader.dart';
import 'package:boorusama/core/downloads/downloader/types.dart';
import 'package:boorusama/core/downloads/sidecar/data.dart';
import 'package:boorusama/core/downloads/sidecar/types.dart';
import 'package:boorusama/foundation/filesystem.dart';
import 'package:boorusama/foundation/loggers.dart';

const _videoMetadata = DownloaderMetadata(
  thumbnailUrl: null,
  fileSize: null,
  siteUrl: null,
  group: null,
  isVideo: true,
);

class _Cache extends Mock implements VideoCacheManager {}

enum _EnqueueOutcome { accepted, rejected, failed }

class _Queue extends Fake implements FileDownloader {
  _Queue(this.outcome);

  final _EnqueueOutcome outcome;
  late final Task task;

  @override
  Future<bool> enqueue(Task task) async {
    this.task = task;
    return switch (outcome) {
      _EnqueueOutcome.accepted => true,
      _EnqueueOutcome.rejected => false,
      _EnqueueOutcome.failed => throw StateError('Queue unavailable'),
    };
  }
}

class _Log extends Fake implements Logger {
  final messages = <String>[];

  @override
  void debug(String serviceName, String message, {String? sensitiveMessage}) {
    messages.add(message);
  }
}

class _FileSystem extends IoFileSystem {
  const _FileSystem(
    this.storagePath, {
    this.mediaOnlyDirectory,
    this.afterCopy,
  });
  final String storagePath;
  final Future<void> Function(String destination)? afterCopy;

  /// Rejects non-media files like Android's shared Pictures folder.
  final String? mediaOnlyDirectory;

  @override
  Future<String> getAppStoragePath() async => storagePath;

  @override
  Future<String> getDownloadPath() async => p.join(storagePath, 'downloads');

  @override
  Future<void> copyFile(String source, String destination) async {
    await super.copyFile(source, destination);
    await afterCopy?.call(destination);
  }

  @override
  Future<void> writeString(String path, String content, {bool flush = false}) {
    if (mediaOnlyDirectory case final directory?
        when p.isWithin(directory, path)) {
      throw FileSystemException(
        'Cannot create file',
        path,
        const OSError('Operation not permitted', 1),
      );
    }
    return super.writeString(path, content, flush: flush);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final fail in [true, false]) {
    test(
      fail
          ? 'a partial cache copy does not block network fallback'
          : 'a file arriving during the cache copy is preserved',
      () async {
        final root = await Directory.systemTemp.createTemp('cache-copy-');
        addTearDown(() => root.delete(recursive: true));
        final cached = await File(p.join(root.path, 'cached.mp4'))
            .writeAsString('cached');
        final target = File(p.join(root.path, 'downloads', 'saved.mp4'));
        final fs = _FileSystem(
          root.path,
          afterCopy: (destination) async {
            if (fail) {
              await File(destination).writeAsString('partial');
              throw const FileSystemException('Copy interrupted');
            }
            await target.writeAsString('existing');
          },
        );
        final cache = _Cache();
        when(() => cache.getCachedVideoPath(any()))
            .thenAnswer((_) async => cached.path);
        final queue = _Queue(_EnqueueOutcome.accepted);
        final downloader = BackgroundDownloader(
          fs: fs,
          sidecarStore: Future.value(
            SidecarStore(directory: root.path, fs: fs),
          ),
          videoCacheManager: cache,
          fileDownloader: queue,
        );
        final result = await downloader.download(
          const DownloadOptions(
            url: 'https://example.org/video.mp4',
            filename: 'saved.mp4',
            metadata: _videoMetadata,
            skipIfExists: true,
          ),
        );
        if (fail) {
          expect(result, isA<DownloadEnqueued>());
          expect(await queue.task.filePath(), target.path);
          expect(target.parent.listSync(), isEmpty);
        } else {
          expect(result, isA<DownloadSkipped>());
          expect(await target.readAsString(), 'existing');
          expect(target.parent.listSync().single.path, target.path);
        }
      },
    );
  }

  for (final outcome in _EnqueueOutcome.values) {
    test(
      'after a cache lookup error, ${outcome.name} network requests '
      '${outcome == _EnqueueOutcome.accepted ? "retain" : "discard"} metadata',
      () async {
        final root = await Directory.systemTemp.createTemp('sidecar-fallback-');
        addTearDown(() => root.delete(recursive: true));
        final fs = _FileSystem(root.path);
        final store = SidecarStore(
          directory: p.join(root.path, 'download-sidecars'),
          fs: fs,
        );
        final cache = _Cache();
        const url = 'https://example.org/media.mp4?token=secret';
        when(() => cache.getCachedVideoPath(url)).thenAnswer(
          (_) async => throw FileSystemException(url, root.path),
        );
        final queue = _Queue(outcome);
        final log = _Log();
        final downloader = BackgroundDownloader(
          fs: fs,
          sidecarStore: Future.value(store),
          videoCacheManager: cache,
          fileDownloader: queue,
          logger: log,
        );
        final target = File(
          p.join(await fs.getDownloadPath(), 'album_video.mp4'),
        );
        await target.parent.create(recursive: true);
        await target.writeAsString('previous');
        final result = await downloader.download(
          DownloadOptions(
            url: url,
            filename: 'album/video.mp4',
            metadata: _videoMetadata,
            sidecar: SidecarSnapshot(
              format: SidecarFormat.tags,
              tags: const ['artist:one'],
              quality: 'original',
            ),
          ),
        );
        final path = p.join(await fs.getDownloadPath(), 'album_video.mp4');
        verify(() => cache.getCachedVideoPath(url)).called(1);
        expect(await queue.task.filePath(), path);
        expect(log.messages.join(), isNot(contains(url)));
        expect(log.messages.join(), isNot(contains(root.path)));
        if (outcome == _EnqueueOutcome.accepted) {
          expect((result as DownloadEnqueued).info.path, path);
          final metadata = DownloaderMetadata.fromJsonString(
            queue.task.metaData,
          );
          expect(metadata.destinationExisted, isTrue);
          await File(path).writeAsString('media');
          await store.complete(metadata.sidecarId!, path);
          expect(await File('$path.txt').readAsString(), 'artist:one\n');
        } else {
          expect(result, isA<DownloadFailure>());
          expect(await Directory(store.directory).list().toList(), isEmpty);
          expect(File('$path.txt').existsSync(), isFalse);
        }
      },
    );
  }

  test(
    'cached media finalizes metadata and skip-existing skips the whole pair',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final root = await Directory.systemTemp.createTemp('sidecar-cache-test-');
      addTearDown(() => root.delete(recursive: true));
      final cached = File(p.join(root.path, 'cached.mp4'));
      await cached.writeAsBytes([1, 2, 3, 4]);
      final cache = _Cache();
      when(
        () => cache.getCachedVideoPath(any()),
      ).thenAnswer((_) async => cached.path);
      final downloader = BackgroundDownloader(
        fs: _FileSystem(p.join(root.path, 'app')),
        sidecarStore: Future.value(
          SidecarStore(
            directory: p.join(root.path, 'app', 'download-sidecars'),
            fs: _FileSystem(p.join(root.path, 'app')),
          ),
        ),
        videoCacheManager: cache,
      );
      final options = DownloadOptions(
        url: 'https://example.org/video.mp4',
        filename: r'../folder\video.mp4',
        path: p.join(root.path, 'downloads'),
        skipIfExists: true,
        metadata: _videoMetadata,
        sidecar: SidecarSnapshot(
          format: SidecarFormat.tags,
          tags: const ['artist:one'],
          quality: 'original',
        ),
      );
      final result = await downloader.download(options);
      expect(
        result,
        isA<DownloadCompleted>(),
        reason: result is DownloadFailure
            ? result.error.getErrorMessage()
            : null,
      );
      final completed = result as DownloadCompleted;
      expect(completed.source, DownloadCompletionSource.cache);
      expect(
        completed.info.path,
        p.join(root.path, 'downloads', '.._folder_video.mp4'),
      );
      expect(await File(completed.info.path).readAsBytes(), [1, 2, 3, 4]);
      final sidecar = File('${completed.info.path}.txt');
      expect(await sidecar.readAsString(), 'artist:one\n');

      await sidecar.delete();
      expect(await downloader.download(options), isA<DownloadSkipped>());
      expect(sidecar.existsSync(), isFalse);
    },
  );

  const cases = [
    (skip: true, cached: true, outcome: 'preserved before copying'),
    (skip: true, cached: false, outcome: 'preserved before enqueueing'),
    (skip: false, cached: true, outcome: 'replaced when skipping is disabled'),
  ];
  for (final c in cases) {
    test(
      'a file arriving in the default folder is ${c.outcome}',
      () async {
        final root = await Directory.systemTemp.createTemp('sidecar-race-');
        addTearDown(() => root.delete(recursive: true));
        final fs = _FileSystem(root.path);
        final cached = File(p.join(root.path, 'cached.mp4'));
        await cached.writeAsString('cached');
        final target = File(p.join(await fs.getDownloadPath(), 'a_b.mp4'));
        final metadata = File('${target.path}.txt');
        final cache = _Cache();
        when(() => cache.getCachedVideoPath(any())).thenAnswer((_) async {
          await target.parent.create(recursive: true);
          await target.writeAsString('existing');
          await metadata.writeAsString('previous metadata');
          return c.cached ? cached.path : null;
        });
        final store = SidecarStore(
          directory: p.join(root.path, 'download-sidecars'),
          fs: fs,
        );
        final downloader = BackgroundDownloader(
          fs: fs,
          sidecarStore: Future.value(store),
          videoCacheManager: cache,
        );
        final result = await downloader.download(
          DownloadOptions(
            url: 'https://example.org/video.mp4',
            filename: 'a/b.mp4',
            skipIfExists: c.skip,
            metadata: _videoMetadata,
            sidecar: SidecarSnapshot(
              format: c.skip ? SidecarFormat.tags : SidecarFormat.off,
              tags: const ['artist:one'],
              quality: 'original',
            ),
          ),
        );
        expect(
          result,
          c.skip ? isA<DownloadSkipped>() : isA<DownloadCompleted>(),
        );
        expect(await target.readAsString(), c.skip ? 'existing' : 'cached');
        expect(await metadata.readAsString(), 'previous metadata');
        if (c.skip) {
          expect((result as DownloadSkipped).info.path, target.path);
          expect(await Directory(store.directory).list().toList(), isEmpty);
        } else {
          expect((result as DownloadCompleted).info.path, target.path);
          expect(Directory(store.directory).existsSync(), isFalse);
        }
      },
    );
  }

  test(
    'media is still saved when its folder rejects the metadata file',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final root = await Directory.systemTemp.createTemp('sidecar-cache-test-');
      addTearDown(() => root.delete(recursive: true));
      final cached = File(p.join(root.path, 'cached.mp4'));
      await cached.writeAsBytes([1, 2, 3, 4]);
      final cache = _Cache();
      when(
        () => cache.getCachedVideoPath(any()),
      ).thenAnswer((_) async => cached.path);
      final downloads = p.join(root.path, 'downloads');
      final fs = _FileSystem(
        p.join(root.path, 'app'),
        mediaOnlyDirectory: downloads,
      );
      final downloader = BackgroundDownloader(
        fs: fs,
        sidecarStore: Future.value(
          SidecarStore(
            directory: p.join(root.path, 'app', 'download-sidecars'),
            fs: fs,
          ),
        ),
        videoCacheManager: cache,
      );

      final result = await downloader.download(
        DownloadOptions(
          url: 'https://example.org/video.mp4',
          filename: 'video.mp4',
          path: downloads,
          metadata: _videoMetadata,
          sidecar: SidecarSnapshot(
            format: SidecarFormat.tags,
            tags: const ['artist:one'],
            quality: 'original',
          ),
        ),
      );

      final completed = result as DownloadCompleted;
      expect(completed.info.metadataSkipped, isTrue);
      expect(await File(completed.info.path).readAsBytes(), [1, 2, 3, 4]);
      expect(File('${completed.info.path}.txt').existsSync(), isFalse);
    },
  );
}
