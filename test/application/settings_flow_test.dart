// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import '../support/boorusama_test_runtime.dart';
import 'support/headless_app_harness.dart';

void main() {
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
