// Flutter imports:
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:flutter_test/flutter_test.dart';

// Project imports:
import 'package:boorusama/core/home/types.dart';
import 'package:boorusama/core/posts/listing/widgets.dart';
import 'package:boorusama/core/settings/types.dart';

import 'support/headless_app_harness.dart';

void main() {
  testWidgets(
    'switches the active booru and reloads posts from the new config',
    (tester) async {
      final harness = await HeadlessAppHarness.mount(
        tester,
        createRuntime: (backend) => backend.createRuntime(
          configs: [backend.config, backend.configB],
          settings: Settings.defaultSettings.copyWith(
            booruConfigSelectorPosition: BooruConfigSelectorPosition.bottom,
          ),
        ),
      );
      final backend = harness.booruBackend;

      await harness.pumpUntilFound(
        find.byType(SliverPostGridImageGridItem),
      );
      expect(find.byType(SliverPostGridImageGridItem), findsNWidgets(2));
      expect(
        backend.postRequests.last.siteUrl,
        backend.config.url,
      );

      final configBSelector = find.byKey(ValueKey(backend.configB.id));
      expect(configBSelector, findsOneWidget);
      await tester.tap(configBSelector);
      await harness.pumpUntil(
        () => backend.postRequestsFor(siteUrl: backend.configB.url).isNotEmpty,
      );
      await harness.settle();

      expect(find.byType(SliverPostGridImageGridItem), findsNWidgets(2));
      expect(
        backend.postRequests.last.siteUrl,
        backend.configB.url,
      );
      expect(
        backend.postRequests.last.resultIds,
        [201, 202],
      );
    },
  );
}
