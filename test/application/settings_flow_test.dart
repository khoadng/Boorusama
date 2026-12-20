// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/settings/types.dart';

import '../support/boorusama_test_runtime.dart';
import 'support/headless_app_harness.dart';

void main() {
  testWidgets(
    'video autoplay defaults on and can be disabled in viewer settings',
    (tester) async {
      final legacy = Settings.defaultSettings.toJson()
        ..remove('autoPlayVideos');
      expect(Settings.fromJson(legacy).viewer.autoPlayVideos, isTrue);
      final harness = await HeadlessAppHarness.mount(tester);
      await harness.settle();
      await harness.driver.openSettings(section: 'Image viewer');
      await harness.driver.tapAndSettle(
        find.text('Auto-play videos'),
        ensureVisible: true,
      );
      final repository =
          harness.runtime.dependencies.settingsRepository
              as MemorySettingsRepository;
      final saved = repository.savedSettings.last;
      expect(Settings.fromJson(saved.toJson()).viewer.autoPlayVideos, isFalse);
      expect(saved.viewer.enableVideoCache, isTrue);
      expect(
        saved.viewer.videoAudioDefaultState,
        Settings.defaultSettings.viewer.videoAudioDefaultState,
      );
    },
  );

  testWidgets(
    'persists a settings change made through the real settings UI',
    (tester) async {
      final harness = await HeadlessAppHarness.mount(tester);
      await harness.settle();

      await harness.driver.openSettings(section: 'Accessibility');
      await harness.driver.tapAndSettle(
        find.text('Reduce animations'),
        ensureVisible: true,
      );

      final settingsRepository =
          harness.runtime.dependencies.settingsRepository
              as MemorySettingsRepository;
      expect(settingsRepository.savedSettings, isNotEmpty);
      expect(settingsRepository.savedSettings.last.reduceAnimations, isTrue);
    },
  );
}
