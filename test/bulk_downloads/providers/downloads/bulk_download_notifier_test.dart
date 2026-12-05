// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:sqlite3/sqlite3.dart';

// Project imports:
import 'package:boorusama/core/bulk_downloads/src/data/repo_sqlite.dart';
import 'package:boorusama/core/bulk_downloads/src/providers/bulk_download_notifier.dart';
import 'package:boorusama/core/bulk_downloads/src/types/bulk_download_error.dart';
import 'package:boorusama/core/bulk_downloads/src/types/download_record.dart';
import 'package:boorusama/core/bulk_downloads/src/types/download_session.dart';
import 'package:boorusama/core/search/selected_tags/search_tag_set.dart';

import 'common.dart';

final _options = DownloadTestConstants.defaultOptions;
const _defaultConfigs = DownloadTestConstants.defaultConfigs;

void main() {
  late Database db;
  late DownloadRepositorySqlite repository;
  late ProviderContainer container;

  setUp(() {
    db = sqlite3.openInMemory();
    repository = DownloadRepositorySqlite(db)..initialize();

    container = createBulkDownloadContainer(
      downloadRepository: repository,
      booruBuilder: MockBooruBuilder(),
    )..read(bulkDownloadProvider);
  });

  tearDown(() {
    db.close();
    container.dispose();
  });

  group('Download Operations', () {
    test('downloads images in specified quality', () async {
      final task = await repository.createTask(
        _options.copyWith(
          quality: 'sample',
        ),
      );

      final notifier = container.read(bulkDownloadProvider.notifier);
      await notifier.downloadFromTaskId(
        task.id,
        downloadConfigs: _defaultConfigs,
      );

      final sessions = await repository.getSessionsByTaskId(task.id);
      final records = await repository.getRecordsBySessionId(sessions.first.id);

      expect(records[0].url, equals('test-sample-url-1'));
      expect(records[1].url, equals('test-sample-url-2'));
    });

    test('completes session as allSkipped when all files exist', () async {
      final existChecker = ExistCheckerMock();
      when(() => existChecker.exists(any(), any())).thenReturn(true);

      final task = await repository.createTask(_options);
      final notifier = container.read(bulkDownloadProvider.notifier);

      await notifier.downloadFromTask(
        task,
        downloadConfigs: _defaultConfigs.copyWith(
          existChecker: existChecker,
        ),
      );

      final sessions = await repository.getSessionsByTaskId(task.id);
      expect(sessions.first.status, equals(DownloadSessionStatus.allSkipped));
    });

    test('creates a cloned task with a new ID for a saved task', () async {
      final originalTask = await repository.createTask(_options);
      final notifier = container.read(bulkDownloadProvider.notifier);

      final savedTask = await notifier.createSavedTask(
        originalTask,
        name: 'Test Task',
      );

      expect(savedTask, isNotNull);
      expect(savedTask!.task.id, isNot(equals(originalTask.id)));
      expect(savedTask.task.tags, equals(originalTask.tags));
      expect(savedTask.task.path, equals(originalTask.path));
      expect(savedTask.task.quality, equals(originalTask.quality));
      expect(savedTask.task.perPage, equals(originalTask.perPage));
      expect(savedTask.task.skipIfExists, equals(originalTask.skipIfExists));
    });

    test('reflects saved task changes in active sessions', () async {
      final originalTask = await repository.createTask(_options);
      final notifier = container.read(bulkDownloadProvider.notifier);
      await notifier.createSavedTask(originalTask);

      final savedTasks = await repository.getSavedTasks();
      expect(savedTasks.length, equals(1));
      final savedTask = savedTasks.first;
      final task = savedTask.task;

      final editedTask = savedTask.copyWith(
        name: 'new_name',
        task: task.copyWith(tags: 'new_tag'),
      );
      await notifier.editSavedTask(editedTask);

      final savedTasksAfterEdit = await repository.getSavedTasks();
      final savedTaskAfterEdit = savedTasksAfterEdit.first;

      expect(savedTasksAfterEdit.length, equals(1));
      expect(savedTaskAfterEdit.task.tags, equals('new_tag'));
      expect(savedTaskAfterEdit.name, equals('new_name'));

      await notifier.runSavedTask(
        savedTaskAfterEdit,
        downloadConfigs: _defaultConfigs,
      );

      final sessions = await repository.getSessionsByTaskId(task.id);
      expect(sessions.length, equals(1));

      final state = container.read(bulkDownloadProvider);
      final activeSession = state.sessions.first;
      expect(activeSession.task.tags, equals('new_tag'));
    });
  });

  group('Error Scenarios', () {
    final emptyTagCases = [
      (label: 'no tags', tags: SearchTagSet.empty()),
      (label: 'empty string', tags: SearchTagSet.fromString('')),
      (label: 'whitespace-only', tags: SearchTagSet.fromString('   ')),
    ];

    for (final c in emptyTagCases) {
      test('fails when given ${c.label}', () async {
        final task = await repository.createTask(
          _options.copyWith(tags: c.tags),
        );

        final notifier = container.read(bulkDownloadProvider.notifier);
        await notifier.downloadFromTaskId(
          task.id,
          downloadConfigs: _defaultConfigs,
        );

        final sessions = await repository.getSessionsByTaskId(task.id);
        expect(sessions.length, equals(1));
        expect(sessions.first.status, equals(DownloadSessionStatus.failed));
        expect(sessions.first.error, const EmptyTagsError().toString());
      });
    }

    test('fails when directory does not exist', () async {
      final task = await repository.createTask(_options);
      final notifier = container.read(bulkDownloadProvider.notifier);

      await notifier.downloadFromTask(
        task,
        downloadConfigs: _defaultConfigs.copyWith(
          directoryExistChecker: const AlwaysNotExistsDirectoryExistChecker(),
        ),
      );

      final sessions = await repository.getSessionsByTaskId(task.id);
      expect(sessions.length, equals(1));
      expect(sessions.first.status, equals(DownloadSessionStatus.failed));
      expect(
        sessions.first.error,
        equals(const DirectoryNotFoundError().toString()),
      );
    });
  });

  group('Record Updates', () {
    test('skips update for already completed records', () async {
      final task = await repository.createTask(_options);
      final notifier = container.read(bulkDownloadProvider.notifier);
      await notifier.downloadFromTaskId(
        task.id,
        downloadConfigs: _defaultConfigs,
      );

      final sessions = await repository.getSessionsByTaskId(task.id);
      final records = await repository.getRecordsBySessionId(sessions.first.id);
      final record = records.first;

      await notifier.updateRecordFromTaskStream(
        sessions.first.id,
        record.downloadId!,
        DownloadRecordStatus.completed,
      );

      await notifier.updateRecordFromTaskStream(
        sessions.first.id,
        record.downloadId!,
        DownloadRecordStatus.completed,
      );

      expect(container.read(bulkDownloadProvider).error, isNull);

      final updatedRecord = await repository.getRecordByDownloadId(
        sessions.first.id,
        record.downloadId!,
      );
      expect(updatedRecord?.status, equals(DownloadRecordStatus.completed));
    });
  });

  group('Blacklisted Tags', () {
    test('merges blacklisted tags from task and configuration', () async {
      final task = await repository.createTask(
        _options.copyWith(
          blacklistedTags: () => '["tag1", "tag2"]',
        ),
      );

      final notifier = container.read(bulkDownloadProvider.notifier);

      await notifier.downloadFromTask(
        task,
        downloadConfigs: _defaultConfigs.copyWith(
          blacklistedTags: {'tag3', 'tag4'},
        ),
      );

      final sessions = await repository.getSessionsByTaskId(task.id);
      final records = await repository.getRecordsBySessionId(sessions.first.id);

      final recordUrls = records.map((r) => r.url).toList();
      expect(recordUrls, isNot(contains('test-original-url-1')));
      expect(recordUrls, isNot(contains('test-original-url-2')));
      expect(recordUrls, contains('test-original-url-3'));
    });
  });
}
