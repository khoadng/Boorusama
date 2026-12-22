// Dart imports:
import 'dart:async';
import 'dart:convert';
import 'dart:io';

// Flutter imports:
import 'package:flutter/services.dart';

// Package imports:
import 'package:archive/archive.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/material.dart';
import 'package:oktoast/oktoast.dart';
import 'package:shelf/shelf.dart' as shelf;

// Project imports:
import 'package:boorusama/core/app_scope.dart';
import 'package:boorusama/core/backups/preparation/version_checking.dart';
import 'package:boorusama/core/backups/servers/server.dart';
import 'package:boorusama/core/backups/transfer/export/export_data_page.dart';
import 'package:boorusama/core/backups/types.dart';
import 'package:boorusama/core/backups/types/backup_data_source.dart';
import 'package:boorusama/core/backups/utils/data_converter.dart';
import 'package:boorusama/core/backups/sources/providers.dart';
import 'package:boorusama/core/backups/widgets/backup_restore_tile.dart';
import 'package:boorusama/core/backups/widgets/data_transfer_card.dart';
import 'package:boorusama/core/backups/widgets/manual_backup_page.dart';
import 'package:boorusama/core/backups/zip/backup_notifier.dart';
import 'package:boorusama/core/search/saved/providers.dart';
import 'package:boorusama/core/search/saved/types.dart';
import 'package:boorusama/core/search/selected_tags/types.dart';
import 'package:boorusama/core/settings/src/pages/backup_and_restore_page.dart';
import 'package:boorusama/core/settings/types.dart';
import 'package:boorusama/core/tags/favorites/types.dart';
import 'package:boorusama/core/widgets/reboot.dart';
import 'package:boorusama/foundation/applock/types.dart';
import 'package:boorusama/foundation/filesystem.dart';
import 'package:boorusama/foundation/networking.dart';
import 'package:boorusama/foundation/platform.dart';

import '../support/boorusama_test_runtime.dart';
import 'support/fake_booru_backend.dart';
import 'support/fake_image_dio.dart';
import 'support/headless_app_harness.dart';

void main() {
  testWidgets('restores a backup file through the picker boundary', (
    tester,
  ) async {
    final picker = TestAppFilePicker(filePath: '/memory/settings.json');
    final source = _RecordingBackupSource();

    await tester.pumpWidget(
      BoorusamaAppScope(
        runtime: createTestBoorusamaRuntime(appFilePicker: picker),
        child: OKToast(
          duration: Duration.zero,
          child: MaterialApp(
            home: Scaffold(
              body: DefaultBackupTile(
                source: source,
                title: 'Test backup',
                icon: Icons.settings,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pump();

    try {
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import'));
      await tester.pump();

      expect(source.importedPaths, ['/memory/settings.json']);
    } finally {
      dismissAllToast();
      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
    }
  });

  testWidgets('restores settings but keeps the device app lock', (
    tester,
  ) async {
    final backend = FakeBooruBackend();
    final picker = TestAppFilePicker(filePath: '/memory/settings.json');
    final fileSystem = MemoryAppFileSystem();
    await fileSystem.writeString(
      '/memory/settings.json',
      jsonEncode(
        Settings.defaultSettings
            .copyWith(
              currentBooruConfigId: backend.config.id,
              appLockType: AppLockType.biometrics,
              appLockTimeoutSeconds: 0,
            )
            .toJson(),
      ),
    );

    final harness = await HeadlessAppHarness.mount(
      tester,
      booruBackend: backend,
      createRuntime: (backend) => backend.createRuntime(
        appFilePicker: picker,
        fileSystem: fileSystem,
      ),
    );
    await harness.settle();

    await harness.driver.openSettings(section: 'Backup and Restore');
    expect(find.byType(BackupAndRestorePage), findsOneWidget);

    await harness.driver.tapAndSettle(
      find.textContaining('Advanced'),
      ensureVisible: true,
    );

    expect(find.byType(ManualBackupPage), findsOneWidget);
    final settingsTile = find.ancestor(
      of: find.text('Settings').last,
      matching: find.byType(DefaultBackupTile),
    );
    await tester.tap(
      find.descendant(
        of: settingsTile,
        matching: find.byIcon(Icons.more_vert),
      ),
    );
    await tester.pump();
    await harness.pumpUntilFound(find.text('Import'));
    await tester.tap(find.text('Import').last);
    await harness.settle();

    expect(picker.pickedFiles, ['/memory/settings.json']);
    final saved =
        (harness.runtime.dependencies.settingsRepository
                as MemorySettingsRepository)
            .savedSettings
            .last;
    expect(saved.appLockType, AppLockType.none);
    expect(saved.appLockTimeoutSeconds, 30);
  });

  testWidgets(
    'a full backup made before opening favorites carries them, and '
    'restoring it brings them back with their collections without '
    'duplicating a favorite that is already there',
    (tester) async {
      final directory = Directory.systemTemp.createTempSync(
        'boorusama_backup_flow_',
      );
      addTearDown(() => directory.deleteSync(recursive: true));
      final savedTags = [
        FavoriteTag(
          name: 'cityscape',
          createdAt: DateTime.utc(2020),
          updatedAt: null,
          labels: null,
        ),
        FavoriteTag(
          name: 'rating:safe score:>=20',
          createdAt: DateTime.utc(2021),
          updatedAt: DateTime.utc(2022),
          labels: const ['daily', 'reference'],
          queryType: QueryType.simple,
        ),
      ];
      final repository = MemoryFavoriteTagRepository();
      await repository.createFrom(savedTags);
      final picker = TestAppFilePicker(directoryPath: directory.path);

      const permissionChannel = MethodChannel(
        'flutter.baseflow.com/permissions/methods',
      );
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(
        permissionChannel,
        (call) async => call.method == 'checkPermissionStatus' ? 1 : null,
      );
      addTearDown(
        () => messenger.setMockMethodCallHandler(permissionChannel, null),
      );

      final harness = await HeadlessAppHarness.mount(
        tester,
        additionalOverrides: [
          deterministicFaviconDioOverride(),
          deterministicImageDioOverride(),
        ],
        createRuntime: (backend) => backend.createRuntime(
          platform: AppPlatform.android,
          favoriteTagRepository: repository,
          appFilePicker: picker,
          fileSystem: _BackupFlowFileSystem(directory.path),
        ),
      );
      await harness.settle();
      await harness.driver.openSettings(section: 'Backup and Restore');
      expect(find.byType(BackupAndRestorePage), findsOneWidget);

      final exportCard = find.ancestor(
        of: find.text('Export'),
        matching: find.byType(DataTransferCard),
      );
      expect(exportCard, findsOneWidget);
      await tester.ensureVisible(exportCard);

      await tester.tap(exportCard);
      // Let disk I/O and the ZIP isolate progress between widget pumps.
      for (var i = 0; i < 200 && harness.read(backupProvider).isActive; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      await harness.settle();

      final state = harness.read(backupProvider);
      expect(state.status, BackupStatus.completed, reason: state.error);
      expect(picker.pickedDirectories, [directory.path]);
      final archive = ZipDecoder().decodeBytes(
        File(state.exportResult!.filePath).readAsBytesSync(),
      );
      final manifest = jsonDecode(
        utf8.decode(archive.findFile('manifest.json')!.readBytes()!),
      ) as Map<String, dynamic>;
      final sourceFiles = manifest['sourceFiles'] as Map<String, dynamic>;
      expect(manifest['failed'], isEmpty);
      expect(
        [...sourceFiles.keys, ...manifest['skipped'] as List<dynamic>],
        unorderedEquals([
          'profiles',
          'settings',
          'favorite_tags',
          'blacklisted_tags',
          'bookmarks',
          'search_histories',
          'downloads',
        ]),
      );

      final tagsFile = archive.findFile(
        sourceFiles['favorite_tags'] as String,
      )!;
      final tagsPayload = jsonDecode(
        utf8.decode(tagsFile.readBytes()!),
      ) as Map<String, dynamic>;
      final exported = [
        for (final item in tagsPayload['data'] as List<dynamic>)
          item as Map<String, dynamic>,
      ];
      expect(
        exported.map((e) => e['tags']),
        unorderedEquals([
          ['cityscape'],
          ['rating:safe score:>=20'],
        ]),
      );
      expect(
        {for (final e in exported) e['name']: e['queryType']},
        {'cityscape': 'null', 'rating:safe score:>=20': 'simple'},
      );
      expect(
        exported.map((e) => e['name']),
        unorderedEquals(['cityscape', 'rating:safe score:>=20']),
      );

      await harness.teardown();
      final favoritesFile = File('${directory.path}/favorites.json')
        ..writeAsBytesSync(tagsFile.readBytes()!);
      final restoredStore = MemorySavedSearchRepository();
      await restoredStore.seed(const [
        SavedSearchDraft(tags: ['cityscape'], collections: ['mine']),
      ]);
      await tester.pumpWidget(
        BoorusamaAppScope(
          runtime: createTestBoorusamaRuntime(
            appFilePicker: TestAppFilePicker(filePath: favoritesFile.path),
            savedSearchRepository: restoredStore,
            fileSystem: _BackupFlowFileSystem(directory.path),
          ),
          child: OKToast(
            duration: Duration.zero,
            child: MaterialApp(
              home: Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => ref
                      .watch(favoriteTagsBackupSourceProvider)
                      .buildTile(context),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.tap(find.byIcon(Icons.more_vert));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Import'));
      for (var i = 0; i < 200 && restoredStore.searches.length < 2; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 20)),
        );
        await tester.pump();
      }
      dismissAllToast();

      expect(
        restoredStore.searches.map((e) => e.tags),
        unorderedEquals([
          ['cityscape'],
          ['rating:safe score:>=20'],
        ]),
      );
      expect(
        restoredStore.searches
            .singleWhere((e) => e.tags.single == 'rating:safe score:>=20')
            .collections,
        unorderedEquals(['daily', 'reference']),
      );
      expect(
        restoredStore.searches
            .singleWhere((e) => e.tags.single == 'cityscape')
            .collections,
        ['mine'],
      );
      expect(
        restoredStore.searches
            .singleWhere((e) => e.tags.single == 'rating:safe score:>=20')
            .createdAt
            .toUtc(),
        DateTime.utc(2021),
      );

      await tester.pumpWidget(const SizedBox());
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 30));
    },
  );
  testWidgets(
    'restoring favorites while they are still loading keeps and shows the '
    'restored favorites immediately',
    (tester) async {
      final directory = Directory.systemTemp.createTempSync(
        'boorusama_backup_flow_',
      );
      addTearDown(() => directory.deleteSync(recursive: true));
      final now = DateTime.utc(2024);
      final file = File('${directory.path}/favorites.json')
        ..writeAsStringSync(
          encodeData(
            version: kFavoriteSearchesExportVersion,
            exportDate: now,
            exportVersion: null,
            payload: encodeFavoritePayload([
              SavedSearch(
                id: '1',
                tags: const ['cat'],
                createdAt: now,
                updatedAt: now,
              ),
              SavedSearch(
                id: '2',
                tags: const ['dog'],
                createdAt: now,
                updatedAt: now,
              ),
            ]),
          ),
        );
      final inner = MemorySavedSearchRepository();
      await inner.seed(const []);
      final firstReadGate = Completer<void>();
      final repo = _DelayedFirstReadSavedSearchRepository(inner, firstReadGate);

      await tester.pumpWidget(
        BoorusamaAppScope(
          runtime: createTestBoorusamaRuntime(
            appFilePicker: TestAppFilePicker(filePath: file.path),
            savedSearchRepository: repo,
            fileSystem: _BackupFlowFileSystem(directory.path),
          ),
          child: OKToast(
            duration: Duration.zero,
            child: MaterialApp(
              home: Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => Column(
                    children: [
                      ref
                          .watch(favoriteTagsBackupSourceProvider)
                          .buildTile(context),
                      for (final s
                          in ref.watch(savedSearchesProvider).valueOrNull ??
                              const <SavedSearch>[])
                        Text('saved:${s.query}'),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      try {
        await tester.tap(find.byIcon(Icons.more_vert));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Import'));
        await tester.pump();
        firstReadGate.complete();

        for (
          var i = 0;
          i < 200 && find.text('saved:dog').evaluate().isEmpty;
          i++
        ) {
          await tester.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 20)),
          );
          await tester.pump();
        }

        expect(find.text('saved:cat'), findsOneWidget);
        expect(find.text('saved:dog'), findsOneWidget);
      } finally {
        dismissAllToast();
        await tester.pumpWidget(const SizedBox());
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 30));
      }
    },
  );

  testWidgets(
    'Send uses current Wi-Fi after restart and stops when Wi-Fi is lost',
    (tester) async {
      final server = _FakeTransferServer();
      final changes = StreamController<List<ConnectivityResult>>.broadcast();
      addTearDown(changes.close);
      final harness = await HeadlessAppHarness.mount(
        tester,
        additionalOverrides: [
          deterministicFaviconDioOverride(),
          deterministicImageDioOverride(),
          dataSyncServerProvider.overrideWithValue(server),
          connectivityProvider.overrideWith((_) => changes.stream),
          localIPAddressProvider.overrideWith((_) => '192.168.1.24'),
        ],
        createRuntime: (backend) =>
            backend.createRuntime(platform: AppPlatform.android),
      );
      await harness.settle();
      // The connectivity plugin only reports changes. Restarting after
      // import leaves the device connected to the same Wi-Fi network.
      final oldScope = harness.container;
      Reboot.start(tester.element(find.byType(MaterialApp).first), null);
      await tester.pump();
      await tester.pump();
      await harness.settle();
      expect(harness.container, isNot(same(oldScope)));
      await harness.driver.openSettings(section: 'Backup and Restore');
      expect(find.byType(BackupAndRestorePage), findsOneWidget);

      await tester.tap(find.text('Send'));
      await tester.pump();
      await harness.pumpUntilFound(find.text('Broadcasting'));
      expect(find.text('http://192.168.1.24:8765'), findsOneWidget);

      changes.add([ConnectivityResult.mobile]);
      await tester.pump();
      await harness.settle();
      expect(find.text('Broadcasting'), findsNothing);
      expect(server.isRunning, isFalse);

      changes.add([ConnectivityResult.wifi]);
      await tester.pump();
      await harness.pumpUntilFound(find.text('Broadcasting'));

      await tester.binding.handlePopRoute();
      await tester.pump();
      await harness.settle();

      expect(find.byType(ExportDataPage), findsNothing);
      expect(find.byType(BackupAndRestorePage), findsOneWidget);
      expect(server.isRunning, isFalse);
    },
  );
}

final class _DelayedFirstReadSavedSearchRepository
    extends SavedSearchRepository {
  _DelayedFirstReadSavedSearchRepository(this._inner, this._firstReadGate);

  final MemorySavedSearchRepository _inner;
  final Completer<void> _firstReadGate;
  var _firstRead = true;

  @override
  Future<List<SavedSearch>> getAll() async {
    if (!_firstRead) return _inner.getAll();
    _firstRead = false;
    final snapshot = await _inner.getAll();
    await _firstReadGate.future;
    return snapshot;
  }

  @override
  Future<T> write<T>(T Function(SavedSearchBatch batch) edit) =>
      _inner.write(edit);

  @override
  Future<bool> isSeeded() => _inner.isSeeded();

  @override
  Future<void> seed(List<SavedSearchDraft> drafts) => _inner.seed(drafts);
}

final class _BackupFlowFileSystem extends IoFileSystem {
  const _BackupFlowFileSystem(this.storagePath);

  final String storagePath;

  @override
  Future<String> getAppStoragePath() async => storagePath;
}

final class _RecordingBackupSource implements BackupDataSource {
  final importedPaths = <String>[];

  @override
  String get id => 'test';

  @override
  int get priority => 0;

  @override
  String get displayName => 'Test backup';

  @override
  BackupCapabilities get capabilities => BackupCapabilities(
    server: ServerCapability(
      export: (_) async => shelf.Response.ok(''),
      prepareImport: (_, _) async => _preparation,
    ),
    file: FileCapability(
      export: (_) async {},
      prepareImport: (path, _) async {
        importedPaths.add(path);
        return _preparation;
      },
    ),
  );

  @override
  Widget buildTile(BuildContext context) =>
      throw UnimplementedError('The test mounts DefaultBackupTile directly');

  static const _preparation = ImportPreparation(
    versionCheck: VersionCheckInfo(
      result: VersionCheckResult.compatible,
      currentVersion: null,
      importVersion: null,
    ),
    executeImport: _completeImport,
  );

  static Future<void> _completeImport() async {}
}

final class _FakeTransferServer implements AppServerInterface {
  @override
  var isRunning = false;
  @override
  var isBroadcasting = false;
  @override
  ServerInfo? serverInfo;

  @override
  String get serverName => 'Test phone';
  @override
  String get appVersion => '4.7.0';

  @override
  Future<ServerInfo?> startServer(String address) async {
    isRunning = true;
    return serverInfo = ServerInfo(host: address, port: 8765);
  }

  @override
  Future<void> startBroadcast() async => isBroadcasting = true;

  @override
  Future<void> stopServer() async {
    isRunning = false;
    isBroadcasting = false;
    serverInfo = null;
  }

  @override
  Future<void> dispose() => stopServer();
}
