// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';

// Project imports:
import 'package:boorusama/core/config_widgets/website_logo.dart';

import '../support/boorusama_test_runtime.dart';
import 'support/headless_app_harness.dart';

void main() {
  testWidgets('launches a post source from the real details flow', (
    tester,
  ) async {
    final launcher = RecordingExternalUrlLauncher();
    final harness = await HeadlessAppHarness.mount(
      tester,
      createRuntime: (backend) => backend.createRuntime(
        externalUrlLauncher: launcher,
      ),
    );

    await harness.openFirstPost();

    await harness.driver.tapAndSettle(find.byType(KurumiInfoCircleIcon).first);

    final sourceLogo = find.byType(ConfigAwareWebsiteLogo);
    expect(sourceLogo, findsOneWidget);
    await tester.tap(sourceLogo);

    expect(
      launcher.launched.single.$1.toString(),
      'https://source.booru.test/101',
    );
  });
}
