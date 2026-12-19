// Dart imports:
import 'dart:io';

// Package imports:
import 'package:background_downloader/background_downloader.dart';
import 'package:cache_manager/cache_manager.dart';
import 'package:foundation/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:uuid/uuid.dart';

// Project imports:
import '../../../foundation/filesystem.dart';
import '../../../foundation/loggers.dart';
import '../../ddos/solver/types.dart';
import '../downloader/types.dart';
import '../path/types.dart';
import '../sidecar/data.dart';
import '../sidecar/types.dart';

class BackgroundDownloader implements DownloadService {
  const BackgroundDownloader({
    this.videoCacheManager,
    this.fileDownloader,
    this.androidSdkInt,
    this.logger,
    required this.fs,
    required this.sidecarStore,
  });

  final VideoCacheManager? videoCacheManager;
  final FileDownloader? fileDownloader;
  final int? androidSdkInt;
  final Logger? logger;
  final AppFileSystem fs;
  final Future<SidecarStore> sidecarStore;

  FileDownloader get _downloader => fileDownloader ?? FileDownloader();

  @override
  Future<DownloadResult> download(DownloadOptions options) async {
    final pathInfo = PathInfo.from(options.path);

    final (targetDir, baseDirectory, error) = switch (pathInfo) {
      // Valid Android paths with public directory
      AndroidInternalStorage(:final publicDirectory?, :final path) ||
      AndroidSdCardStorage(
        :final publicDirectory?,
        :final path,
      ) => (path, BaseDirectory.root, null),

      // Android paths without public directory - check scoped storage
      final AndroidPathInfo pathInfo
          when pathInfo.requiresPublicDirectory(androidSdkInt) =>
        (
          null,
          BaseDirectory.root,
          _createScopedStorageError(options.filename, pathInfo.path),
        ),

      // Android paths without public directory - pre-scoped storage
      AndroidInternalStorage(:final path) ||
      AndroidSdCardStorage(:final path) ||
      AndroidOtherStorage(:final path) => (path, BaseDirectory.root, null),

      // iOS/Desktop - allow custom paths
      IOSPath(:final path) ||
      DesktopPath(:final path) => (path, BaseDirectory.root, null),

      // Invalid cases - return errors
      InvalidPath(:final path) => (
        null,
        BaseDirectory.root,
        _createInvalidPathError(options.filename, path),
      ),

      UnsupportedPlatform(:final path) => (
        null,
        BaseDirectory.root,
        _createUnsupportedPlatformError(options.filename, path),
      ),

      // Default path - use system default
      DefaultPath() => await _getDefaultDirectory(),
    };

    // Fail fast if validation error
    if (error != null) {
      return DownloadFailure(error);
    }

    return _executeDownload(
      targetDir: targetDir,
      baseDirectory: baseDirectory,
      options: options,
    );
  }

  @override
  Future<bool> cancelAll(String group) {
    return _downloader.cancelAll(group: group);
  }

  @override
  Future<void> pauseAll(String group) {
    return _downloader.pauseAll(group: group);
  }

  @override
  Future<void> resumeAll(String group) {
    return _downloader.resumeAll(group: group);
  }

  Future<DownloadResult> _executeDownload({
    required String? targetDir,
    required BaseDirectory baseDirectory,
    required DownloadOptions options,
  }) async {
    try {
      final destination = DownloadDestination(
        directory: targetDir ?? await Task.baseDirectoryPath(baseDirectory),
        filename: options.filename,
      );
      final skipIfExists = options.skipIfExists ?? false;
      final metadata = options.metadata;
      final replacing =
          !skipIfExists &&
          metadata?.group == null &&
          fs.fileExistsSync(destination.path);
      final taskMetadata = replacing
          ? DownloaderMetadata.fromJson({
              ...?metadata?.toJson(),
              'destinationExisted': true,
            })
          : metadata;
      var task = DownloadTask(
        url: options.url,
        filename: destination.filename,
        allowPause: true,
        retries: 1,
        baseDirectory: baseDirectory,
        directory: targetDir == null ? '' : destination.directory,
        updates: Updates.statusAndProgress,
        metaData: taskMetadata?.toJsonString() ?? '',
        headers: options.headers,
        group: options.metadata?.group ?? FileDownloader.defaultGroup,
        requiresWiFi: options.networkConstraint.requiresWiFi,
      );

      // The plugin strips a leading separator, which can redirect UNC paths.
      if (!p.equals(await task.filePath(), destination.path)) {
        return DownloadFailure(
          _createInvalidPathError(destination.filename, destination.directory),
        );
      }
      final info = DownloadTaskInfo(path: destination.path, id: task.taskId);
      if (skipIfExists && fs.fileExistsSync(info.path)) {
        return DownloadSkipped(info);
      }

      SidecarStore? sidecars;
      var metadataSkipped = false;
      if (options.sidecar case final snapshot?
          when snapshot.format != SidecarFormat.off) {
        sidecars = await _prepareSidecar(
          task.taskId,
          destination.path,
          snapshot,
        );
        if (sidecars == null) {
          metadataSkipped = true;
        } else {
          task = task.copyWith(
            metaData: DownloaderMetadata.fromJson({
              ...?taskMetadata?.toJson(),
              'sidecarId': task.taskId,
            }).toJsonString(),
            options: TaskOptions(onTaskFinished: onBackgroundSidecarFinished),
          );
        }
      }

      DownloadResult? result;
      try {
        result =
            await _tryDownloadFromCache(info, options) ??
            await _enqueueIfNeeded(task, info, skipIfExists);
      } finally {
        if (result is! DownloadEnqueued && result is! DownloadCompleted) {
          await sidecars?.discard(task.taskId);
        }
      }

      if (result case DownloadCompleted(:final info) when sidecars != null) {
        try {
          await sidecars.complete(task.taskId, info.path);
        } catch (error) {
          logger?.error(
            'BackgroundDownloader',
            'Metadata finalization failed: ${error.runtimeType}',
            sensitiveMessage: error.toString(),
          );
        }
      }
      return metadataSkipped ? result.withMetadataSkipped() : result;
    } on FileSystemException catch (e) {
      return DownloadFailure(
        FileSystemDownloadError(
          savedPath: const None(),
          fileName: options.filename,
          error: e,
        ),
      );
    } catch (e) {
      return DownloadFailure(
        GenericDownloadError(
          savedPath: const None(),
          fileName: options.filename,
          message: e.toString(),
        ),
      );
    }
  }

  Future<DownloadResult> _enqueueIfNeeded(
    DownloadTask task,
    DownloadTaskInfo info,
    bool skipIfExists,
  ) async {
    if (skipIfExists && fs.fileExistsSync(info.path)) {
      return DownloadSkipped(info);
    }
    _log('Enqueueing download');
    if (!await _downloader.enqueue(task)) {
      return DownloadFailure(
        GenericDownloadError(
          savedPath: const None(),
          fileName: task.filename,
          message: 'Download could not be enqueued',
        ),
      );
    }
    return DownloadEnqueued(info);
  }

  Future<DownloadResult?> _tryDownloadFromCache(
    DownloadTaskInfo info,
    DownloadOptions options,
  ) async {
    final isVideo = options.metadata?.isVideo ?? false;

    if (videoCacheManager case final vcm? when isVideo) {
      try {
        final cachedPath = await vcm.getCachedVideoPath(options.url);
        if (cachedPath == null) return null;
        final result = await _copyCachedContentToTarget(
          cachedPath,
          info,
          options.skipIfExists ?? false,
        );
        if (result is DownloadCompleted) _log('Downloaded from video cache');
        return result;
      } catch (error) {
        logger?.debug(
          'BackgroundDownloader',
          'Video cache unavailable: ${error.runtimeType}',
          sensitiveMessage: error.toString(),
        );
      }
    }

    return null;
  }

  Future<(String?, BaseDirectory, DownloadError?)>
  _getDefaultDirectory() async {
    return switch (await tryGetDownloadDirectory(fs)) {
      DownloadDirectorySuccess(:final path) => (
        path,
        BaseDirectory.root,
        null,
      ),
      DownloadDirectoryFailure() => (
        null,
        BaseDirectory.applicationDocuments,
        null,
      ),
    };
  }

  DownloadError _createScopedStorageError(String filename, String path) {
    return GenericDownloadError(
      savedPath: const None(),
      fileName: filename,
      message:
          'Cannot use path "$path" on Android 11+, please use a public directory like Download or Pictures instead.',
    );
  }

  DownloadError _createInvalidPathError(String filename, String path) {
    return GenericDownloadError(
      savedPath: const None(),
      fileName: filename,
      message: 'Invalid path: $path',
    );
  }

  DownloadError _createUnsupportedPlatformError(String filename, String path) {
    return GenericDownloadError(
      savedPath: const None(),
      fileName: filename,
      message: 'Path "$path" is not supported on this platform',
    );
  }

  Future<DownloadResult> _copyCachedContentToTarget(
    String cachedPath,
    DownloadTaskInfo info,
    bool skipIfExists,
  ) async {
    final directory = p.dirname(info.path);
    if (!fs.directoryExistsSync(directory)) {
      await fs.createDirectory(directory, recursive: true);
    }
    if (skipIfExists && fs.fileExistsSync(info.path)) {
      return DownloadSkipped(info);
    }

    // A failed copy must not leave a partial file that the network fallback
    // would skip. Keep the extension for folders that only accept media.
    final temporary = p.join(
      directory,
      '.boorusama-${const Uuid().v4()}${p.extension(info.path)}',
    );
    var published = false;
    try {
      await fs.copyFile(cachedPath, temporary);
      if (skipIfExists && fs.fileExistsSync(info.path)) {
        return DownloadSkipped(info);
      }
      await fs.renameFile(temporary, info.path);
      published = true;
      return DownloadCompleted(info, source: DownloadCompletionSource.cache);
    } finally {
      if (!published) await fs.deleteFileIfExists(temporary);
    }
  }

  /// Shared media folders such as Android's Pictures only accept media files,
  /// so a destination that rejects the metadata file still gets the media.
  Future<SidecarStore?> _prepareSidecar(
    String taskId,
    String path,
    SidecarSnapshot snapshot,
  ) async {
    final sidecars = await sidecarStore;
    try {
      await sidecars.prepare(taskId, path, snapshot);
      return sidecars;
    } on FileSystemException catch (error) {
      logger?.warn(
        'BackgroundDownloader',
        'Metadata file not allowed at destination: ${error.osError?.errorCode}',
        sensitiveMessage: error.toString(),
      );
      return null;
    }
  }

  void _log(String message) {
    logger?.debug('BackgroundDownloader', message);
  }
}

class TaskResponseAdapter implements HttpResponse {
  const TaskResponseAdapter(
    this._update,
    this.statusCode,
    this.data,
  );

  final TaskStatusUpdate _update;

  @override
  final int? statusCode;
  @override
  final dynamic data;
  @override
  Uri get requestUri => Uri.tryParse(_update.task.url) ?? Uri();
  @override
  Map<String, dynamic> get headers => Map<String, dynamic>.from(
    _update.responseHeaders ?? <String, String>{},
  );
}

class TaskErrorAdapter implements HttpError {
  const TaskErrorAdapter(this._update);
  final TaskStatusUpdate _update;

  @override
  HttpResponse get response {
    final statusCode = switch (_update.exception) {
      final TaskHttpException e => e.httpResponseCode,
      _ => null,
    };

    final body = switch (_update.exception) {
      final TaskHttpException e => e.description,
      _ => null,
    };

    return TaskResponseAdapter(
      _update,
      statusCode,
      body,
    );
  }

  @override
  Uri get requestUri => Uri.tryParse(_update.task.url) ?? Uri();
  @override
  String? get message => _update.exception?.description;
}
