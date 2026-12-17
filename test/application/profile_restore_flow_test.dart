// Dart imports:
import 'dart:io';

// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:kurumi/material.dart';

// Project imports:
import 'package:boorusama/core/backups/utils/data_converter.dart';
import 'package:boorusama/core/backups/widgets/backup_restore_tile.dart';
import 'package:boorusama/core/configs/config/types.dart';
import 'package:boorusama/core/configs/manage/providers.dart';
import 'package:boorusama/core/settings/types.dart';
import 'package:boorusama/foundation/applock/types.dart';
import 'package:boorusama/foundation/pincode/pincode.dart';

import '../support/boorusama_test_runtime.dart';
import 'support/fake_booru_backend.dart';
import 'support/fake_image_dio.dart';
import 'support/headless_app_harness.dart';

void main() {
  testWidgets('restoring profiles from Welcome opens the restored feed', (
    tester,
  ) async {
    final harness = await _mount(tester);
    await harness.driver.tapAndSettle(find.text('Transfer or restore data'));
    await _importProfile(harness);
    expect(tester.takeException(), isNull);
    expect(harness.read(booruConfigProvider).single.name, 'Restored site');
    await harness.waitForListing();
  });

  testWidgets('the device PIN still unlocks the app after profile restore', (
    tester,
  ) async {
    // Rebuilding the app replaces the provider scope while both repositories
    // share the same Hive box. The memory PIN store cannot model that lifetime.
    final root = Directory.systemTemp.createTempSync('restore_pin_');
    Hive.init(root.path);
    addTearDown(() async {
      await Hive.close();
      root.deleteSync(recursive: true);
    });
    const factory = HivePinCredentialRepositoryFactory();
    await tester.runAsync(() async {
      await factory.create().setPin('1234');
    });
    final harness = await _mount(tester, factory: factory);
    await _unlock(harness);
    await harness.driver.openSettings(section: 'Backup and Restore');
    await _importProfile(harness);
    await harness.driver.tapAndSettle(find.text('Sure'));
    await _unlock(harness);
    expect(harness.read(booruConfigProvider).single.name, 'Restored site');
    await harness.waitForListing();
  });
}

Future<HeadlessAppHarness> _mount(
  WidgetTester tester, {
  PinCredentialRepositoryFactory? factory,
}) async {
  final backend = FakeBooruBackend();
  final files = MemoryAppFileSystem();
  const path = '/memory/profiles.json';
  await files.writeString(
    path,
    DataBackupConverter(
      version: 1,
      exportVersion: null,
    ).encodeSingle(backend.config.copyWith(name: 'Restored site').toJson()),
  );
  final harness = await HeadlessAppHarness.mount(
    tester,
    booruBackend: backend,
    viewportSize: kMobileViewport,
    loadImages: true,
    additionalOverrides: [
      deterministicFaviconDioOverride(),
      deterministicImageDioOverride(),
    ],
    createRuntime: (backend) => backend.createRuntime(
      configs: factory == null ? const [] : [backend.config],
      initialConfig: factory == null ? BooruConfig.empty : backend.config,
      settings: Settings.defaultSettings.copyWith(
        appLockType: factory == null ? AppLockType.none : AppLockType.pin,
        appLockTimeoutSeconds: 0,
      ),
      pinCredentialRepositoryFactory: factory,
      fileSystem: files,
      appFilePicker: TestAppFilePicker(filePath: path),
    ),
  );
  await harness.settle();
  return harness;
}

// A profile file runs the same restore executor and app reboot as a full ZIP.
Future<void> _importProfile(HeadlessAppHarness harness) async {
  await harness.driver.tapAndSettle(
    find.textContaining('Advanced'),
    ensureVisible: true,
  );
  final tile = find.ancestor(
    of: find.text('Booru profiles'),
    matching: find.byType(DefaultBackupTile),
  );
  await harness.driver.tapAndSettle(
    find.descendant(of: tile, matching: find.byIcon(Icons.more_vert)),
    ensureVisible: true,
  );
  await harness.driver.tapAndSettle(find.text('Import').last);
}

Future<void> _unlock(HeadlessAppHarness harness) async {
  final tester = harness.tester;
  await _waitForPinPanel(harness, visible: true);
  for (final digit in '1234'.split('')) {
    await tester.tap(find.text(digit).last);
    await tester.pump();
  }
  await _waitForPinPanel(harness, visible: false);
  await harness.settle();
}

// Hive needs disk I/O to reopen the box and PIN verification uses an isolate.
Future<void> _waitForPinPanel(
  HeadlessAppHarness harness, {
  required bool visible,
}) async {
  final tester = harness.tester;
  final prompt = find.byType(PinUnlockPanel);
  for (var i = 0; i < 200 && prompt.evaluate().isNotEmpty != visible; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump();
  }
  expect(prompt, visible ? findsOneWidget : findsNothing);
}
