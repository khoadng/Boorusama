// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/home/src/widgets/booru_scope.dart';
import 'package:boorusama/core/settings/src/pages/settings_page.dart';

import 'support/headless_app_harness.dart';

void main() {
  testWidgets(
    'starts from the test runtime and navigates between primary screens',
    (tester) async {
      final harness = await HeadlessAppHarness.mount(tester);
      await harness.settle();

      expect(find.byType(BooruScope), findsOneWidget);

      await harness.driver.openSettings();

      expect(find.byType(SettingsPage), findsOneWidget);

      final closeSettings = find.byTooltip('Close');
      if (closeSettings.evaluate().isNotEmpty) {
        await tester.tap(closeSettings.last);
      } else {
        await tester.tap(find.byTooltip('Back').last);
      }
      await tester.pump();
      await harness.settle();

      expect(find.byType(BooruScope), findsOneWidget);
    },
  );
}
