// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:kurumi/kurumi.dart';
import 'package:material_ui/material_ui.dart' as material_ui;
import 'package:material_ui/material_ui.dart';

// Project imports:
import 'package:boorusama/core/downloads/sidecar/types.dart';
import 'package:boorusama/core/downloads/urls/providers.dart';
import 'package:boorusama/core/downloads/urls/types.dart';
import 'package:boorusama/core/posts/post/types.dart';
import 'package:boorusama/core/settings/types.dart';

import '../support/boorusama_test_runtime.dart';
import 'support/app_flow_driver.dart';
import 'support/app_flow_finders.dart';
import 'support/headless_app_harness.dart';

void main() {
  testWidgets(
    'resolves quality choices and preserves direct URLs with their media details',
    (tester) async {
      final service = MemoryDownloadService();
      final extractor = _RecordingDownloadExtractor();
      final sources = [
        const DownloadSource.sample(name: 'Sample'),
        const DownloadSource.original(name: 'Original'),
        const DownloadSource(
          url: 'https://listing.invalid/variant.mp4',
          quality: '720p',
          fileSize: 2048,
          name: 'HD video',
        ),
        const DownloadSource(
          url: 'https://listing.invalid/guessed.jpg',
          name: 'Direct',
        ),
      ];
      final harness = await HeadlessAppHarness.mount(
        tester,
        createRuntime: (backend) => backend.createRuntime(
          downloadService: service,
          settings: Settings.defaultSettings.copyWith(
            downloadSidecarFormat: SidecarFormat.json,
          ),
        ),
        additionalOverrides: [
          downloadSourceProvider.overrideWith(
            (ref, config) => _TestDownloadSourceProvider(sources),
          ),
          downloadFileUrlExtractorProvider.overrideWith(
            (ref, config) => extractor,
          ),
        ],
      );

      await harness.openFirstPost();

      final infoButtons = find.byType(KurumiInfoCircleIcon);
      await tester.tap(infoButtons.first);
      await harness.settle();
      await tester.pump(const Duration(milliseconds: 500));
      final downloadControl = find
          .byWidgetPredicate(
            (widget) =>
                widget is material_ui.IconButton && widget.onLongPress != null,
          )
          .first;

      Future<void> selectSource(int index) async {
        final expectedRequestCount = service.requests.length + 1;
        await tester.ensureVisible(downloadControl);
        tester
            .widget<material_ui.IconButton>(downloadControl)
            .onLongPress!
            .call();
        await tester.pump();
        await harness.settle();
        final items = find.byType(KurumiPopupMenuItem);
        expect(items, findsNWidgets(sources.length));
        await tester.tap(items.at(index));
        await harness.pumpUntil(
          () => service.requests.length >= expectedRequestCount,
        );
      }

      await selectSource(1);
      await selectSource(0);
      await selectSource(2);
      await selectSource(3);

      expect(extractor.qualities, ['original', 'sample']);
      expect(
        service.requests.map((request) => request.url),
        [
          'https://authoritative.test/posts/101/original.jpg',
          'https://authoritative.test/posts/101/sample.jpg',
          'https://listing.invalid/variant.mp4',
          'https://listing.invalid/guessed.jpg',
        ],
      );
      expect(
        service.requests.map((request) => request.sidecar?.quality),
        ['original', 'sample', '720p', 'unknown'],
      );
      expect(service.requests[2].metadata?.fileSize, 2048);
    },
  );

  for (final via in PostMenuOpener.values) {
    testWidgets(
      'downloads a post from its grid menu by ${via.label}',
      (tester) async {
        final service = MemoryDownloadService();
        final harness = await HeadlessAppHarness.mount(
          tester,
          createRuntime: (backend) =>
              backend.createRuntime(downloadService: service),
        );

        await harness.waitForListing(postId: 101);

        await harness.driver.openPostMenu(101, via: via);
        await harness.driver.choosePostMenuAction(
          appStrings(tester).download.download,
        );
        await harness.pumpUntil(() => service.requests.isNotEmpty);

        expect(
          service.requests.single.url,
          'https://headless.booru.test/posts/101.jpg',
        );
      },
    );
  }
}

final class _TestDownloadSourceProvider implements DownloadSourceProvider {
  const _TestDownloadSourceProvider(this.sources);

  final List<DownloadSource> sources;

  @override
  List<DownloadSource> getDownloadSources(BuildContext context, Post post) =>
      sources;
}

final class _RecordingDownloadExtractor implements DownloadFileUrlExtractor {
  final qualities = <String>[];

  @override
  Future<DownloadUrlData> getDownloadFileUrl({
    required Post post,
    required String quality,
  }) async {
    qualities.add(quality);
    return DownloadUrlData.urlOnly(
      'https://authoritative.test/posts/${post.id}/$quality.jpg',
      quality: quality,
    );
  }
}
