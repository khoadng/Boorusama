import 'package:kurumi/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:boorusama/core/changelogs/dialog.dart';
import 'package:boorusama/core/configs/create/src/pages/add_booru_page.dart';
import 'package:boorusama/core/configs/create/widgets.dart';
import 'package:boorusama/core/settings/src/pages/backup_and_restore_page.dart';
import 'package:boorusama/core/settings/types.dart';

import 'support/app_flow_finders.dart';
import 'support/application_test_store.dart';
import 'support/fake_booru_backend.dart';
import 'support/headless_app_harness.dart';

void main() {
  for (final viewport in [kMobileViewport, const Size(1280, 800)]) {
    testWidgets('default profile is opt-in and survives restart at $viewport', (
      tester,
    ) async {
      final store = ApplicationTestStore.freshInstall();
      final harness = await store.mount(
        tester,
        backend: FakeBooruBackend(),
        viewportSize: viewport,
      );
      final strings = appStrings(tester).booru;
      final button = find.text(strings.use_default_profile);
      await harness.pumpUntilFound(button);
      expect(store.configs, isEmpty);
      expect(find.textContaining('safebooru'), findsNothing);
      await tester.tap(button);
      await harness.pumpUntil(
        () =>
            store.configs.isNotEmpty &&
            store.settings.currentBooruConfigId == store.configs.single.id,
      );
      await harness.settle();
      expect(button, findsNothing);
      final profile = store.configs.single;
      expect(profile.name, 'Default profile');
      expect(profile.url, 'https://safebooru.donmai.us/');
      expect(profile.login, isNull);
      expect(profile.apiKey, isNull);
      final restarted = await store.remount(tester, previous: harness);
      await restarted.settle();
      expect(store.configs.single.id, profile.id);
      expect(button, findsNothing);
    });
  }

  final languageCases = [
    (device: [const Locale('zh', 'CN')], language: 'zh-CN'),
    (
      device: [
        const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hans'),
      ],
      language: 'zh-CN',
    ),
    (
      device: [
        const Locale.fromSubtags(
          languageCode: 'zh',
          scriptCode: 'Hant',
          countryCode: 'TW',
        ),
      ],
      language: 'zh-TW',
    ),
    (device: [const Locale('zh', 'HK')], language: 'zh-TW'),
    (device: [const Locale('pt', 'PT')], language: 'pt-PT'),
    (device: [const Locale('pt')], language: 'pt-BR'),
    (device: [const Locale('ja')], language: 'ja-JP'),
    (
      device: [const Locale('fa', 'IR'), const Locale('de', 'AT')],
      language: 'de-DE',
    ),
    (device: [const Locale('fa', 'IR')], language: 'en-US'),
  ];

  for (final c in languageCases) {
    testWidgets(
      'a new install on a ${c.device.join(', ')} device starts in ${c.language}',
      (tester) async {
        final store = ApplicationTestStore.freshInstall(
          deviceLocales: c.device,
        );
        await store.mount(tester, backend: FakeBooruBackend());

        expect(store.settings.language, c.language);
        expect(store.settingsRepository.savedSettings, hasLength(1));
      },
    );
  }

  testWidgets('an existing install keeps its chosen language', (tester) async {
    final store = ApplicationTestStore(
      settings: Settings.defaultSettings.copyWith(language: 'en-US'),
      deviceLocales: const [Locale('zh', 'CN')],
    );
    await store.mount(tester, backend: FakeBooruBackend());

    expect(store.settings.language, 'en-US');
    expect(store.settingsRepository.savedSettings, isEmpty);
  });

  testWidgets(
    'a new install on a phone welcomes the user and opens the add-site page without an error',
    (tester) async {
      final store = ApplicationTestStore.freshInstall();
      final harness = await store.mount(
        tester,
        backend: FakeBooruBackend(),
        viewportSize: kMobileViewport,
      );
      final strings = appStrings(tester);

      await harness.pumpUntilFound(
        find.text(strings.booru.welcome_title),
      );
      await harness.settle();
      expect(find.byType(ChangelogDialog), findsNothing);
      expect(find.byType(AddBooruPageInternal), findsNothing);

      await tester.tap(find.text(strings.booru.add_a_site));
      await harness.pumpUntilFound(find.byType(AddBooruPageInternal));
      await harness.settle();

      expect(find.text(strings.booru.site_url_hint), findsOneWidget);
      expect(find.text(strings.booru.validation_empty_url), findsNothing);
    },
  );

  testWidgets(
    'a new install on a wide screen goes from the welcome address field straight to profile setup',
    (tester) async {
      final store = ApplicationTestStore.freshInstall();
      final harness = await store.mount(
        tester,
        backend: FakeBooruBackend(),
        viewportSize: const Size(1280, 800),
      );
      final strings = appStrings(tester);

      await harness.pumpUntilFound(
        find.text(strings.booru.welcome_title),
      );
      await tester.enterText(
        find.descendant(
          of: find.byType(BooruUrlForm),
          matching: find.byType(TextField),
        ),
        FakeBooruBackend.siteUrl,
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();

      await harness.pumpUntilFound(find.byType(BooruConfigNameField));
      expect(find.byType(AddBooruPageInternal), findsNothing);
    },
  );

  testWidgets(
    'a new install can transfer or restore data from the welcome screen',
    (
      tester,
    ) async {
      final store = ApplicationTestStore.freshInstall();
      final harness = await store.mount(
        tester,
        backend: FakeBooruBackend(),
        viewportSize: kMobileViewport,
      );
      final strings = appStrings(tester);

      await harness.pumpUntilFound(
        find.text(strings.booru.welcome_title),
      );
      await tester.tap(find.text(strings.booru.transfer_or_restore_data));
      await harness.pumpUntilFound(find.byType(BackupAndRestorePage));
    },
  );
}
