import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:boorusama/core/configs/create/src/pages/add_booru_page.dart';
import 'package:boorusama/core/settings/types.dart';

import 'support/application_test_store.dart';
import 'support/fake_booru_backend.dart';

void main() {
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

  testWidgets('a new install opens the add-site page with no profile', (
    tester,
  ) async {
    final store = ApplicationTestStore.freshInstall();
    final harness = await store.mount(tester, backend: FakeBooruBackend());

    await harness.pumpUntilFound(tester, find.byType(AddBooruPageInternal));
    expect(store.configs, isEmpty);
  });
}
