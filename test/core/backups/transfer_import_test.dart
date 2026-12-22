import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shelf/shelf.dart' as shelf;
import 'package:shelf/shelf_io.dart' as shelf_io;

import 'package:boorusama/core/backups/sources/json_source.dart';
import 'package:boorusama/core/backups/sources/providers.dart';
import 'package:boorusama/core/backups/transfer/import/import_data_notifier.dart';
import 'package:boorusama/core/backups/types/backup_registry.dart';
import 'package:boorusama/core/backups/utils/db_transfer.dart';
import 'package:boorusama/core/backups/utils/json_handler.dart';
import 'package:boorusama/core/search/histories/providers.dart';
import 'package:boorusama/foundation/filesystem.dart';

import '../../support/fakes/memory_app_file_system.dart';

class _TestSource extends JsonBackupSource<String> {
  _TestSource(Ref ref, String id, List<String> saved)
    : super(
        ref: ref,
        id: id,
        priority: id == 'favorite_tags' ? 1 : 2,
        version: 1,
        appVersion: null,
        dataGetter: () async => '',
        executor: (value, _) async {
          saved.add(value);
        },
        handler: SingleHandler(
          parser: (json) => json['name'] as String,
          encoder: (value) => {'name': value},
        ),
      );

  @override
  String get displayName => id;
  @override
  Widget buildTile(BuildContext context) => const SizedBox.shrink();
}

void main() {
  group('search history transfer', () {
    late MemoryAppFileSystem receiver;
    late String path;

    setUp(() async {
      receiver = MemoryAppFileSystem();
      path = await getSearchHistoryDbPath(receiver);
      await receiver.writeString(path, 'existing history');
    });

    Future<ImportStatus> receive(shelf.Handler handler) async {
      final server = await shelf_io.serve(
        handler,
        InternetAddress.loopbackIPv4,
        0,
      );
      addTearDown(() => server.close(force: true));
      final container = ProviderContainer(
        overrides: [
          appFileSystemProvider.overrideWithValue(receiver),
          allBackupSourcesProvider.overrideWith((ref) {}),
          backupRegistryProvider.overrideWith(
            (ref) =>
                BackupRegistry()
                  ..register(ref.read(searchHistoryBackupSourceProvider)),
          ),
        ],
      );
      addTearDown(container.dispose);
      final provider = importDataProvider('http://127.0.0.1:${server.port}');
      container.listen(provider, (_, _) {});
      await container.read(provider.notifier).startImport();
      final result = container.read(provider);
      expect(result.step, ImportStep.done);
      expect(receiver.fileExistsSync('$path.tmp'), isFalse);
      return result.tasks.single.importStatus;
    }

    test(
      'a 4.6.3 sender with no database leaves local history intact',
      () async {
        final status = await receive(
          (_) => shelf.Response.notFound('Database file not found'),
        );
        expect(status, isA<ImportNoData>());
        expect(await receiver.readString(path), 'existing history');
      },
    );

    test('an unknown route is still an error', () async {
      final status = await receive(
        (_) => shelf.Response.notFound('Not found: search_histories'),
      );
      expect(status, isA<ImportError>());
      expect(await receiver.readString(path), 'existing history');
    });

    test('a bad checksum fails without replacing local history', () async {
      final status = await receive(
        (_) => shelf.Response.ok(
          'incomplete history',
          headers: {'X-File-Checksum': 'invalid'},
        ),
      );
      expect(status, isA<ImportError>());
      expect(await receiver.readString(path), 'existing history');
    });

    test('a database with a valid checksum replaces local history', () async {
      final sender = MemoryAppFileSystem();
      await sender.writeString(path, 'incoming history');
      final status = await receive(
        (_) => createDbStreamResponse(
          fs: sender,
          filePath: path,
          fileName: kSearchHistoryDbName,
        ),
      );
      expect(status, isA<ImportDone>());
      expect(await receiver.readString(path), 'incoming history');
    });
  });

  for (final partial in [false, true]) {
    test(
      '4.6-style transfer finishes after a ${partial ? "partial" : "successful"} import',
      () async {
        final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
        addTearDown(() => server.close(force: true));
        final requests = <String>[];
        server.listen((request) async {
          requests.add('${request.method} ${request.uri.path}');
          final response = request.response;
          if (request.uri.path == '/health') {
            response.statusCode = 204;
          } else if (request.uri.path == '/favorite_tags') {
            response.write(
              '{"version":1,"exportVersion":"4.6.3","data":[{"name":"Vista"}]}',
            );
          } else {
            response.statusCode = 404;
          }
          await response.close();
        });

        final saved = <String>[];
        final container = ProviderContainer(
          overrides: [
            allBackupSourcesProvider.overrideWith((ref) {}),
            backupRegistryProvider.overrideWith(
              (ref) => BackupRegistry()
                ..register(_TestSource(ref, 'favorite_tags', saved))
                ..register(_TestSource(ref, 'profiles', saved)),
            ),
          ],
        );
        addTearDown(container.dispose);
        final url = 'http://127.0.0.1:${server.port}';
        final check = serverCheckProvider(url);
        container.listen(check, (_, _) {});
        await container.read(check.notifier).check();
        expect(container.read(check), ServerCheckStatus.available);
        final provider = importDataProvider(url);
        container.listen(provider, (_, _) {});
        final notifier = container.read(provider.notifier);
        if (!partial) notifier.toggleTask('profiles');
        await notifier.startImport();
        final result = container.read(provider);
        expect(result.step, ImportStep.done);
        expect(saved, ['Vista']);
        expect(result.tasks.first.importStatus, isA<ImportDone>());
        if (partial) expect(result.tasks.last.importStatus, isA<ImportError>());
        expect(result.reloadPayload, isNull);
        expect(requests, [
          'GET /health',
          'GET /favorite_tags',
          if (partial) 'GET /profiles',
        ]);
      },
    );
  }
}
