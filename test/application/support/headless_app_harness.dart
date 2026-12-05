// Dart imports:
import 'dart:io';

// Flutter imports:
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

// Package imports:
import 'package:background_downloader/background_downloader.dart' as bg;
import 'package:cache_manager/cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:oktoast/oktoast.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:go_router/go_router.dart';

// Project imports:
import 'package:boorusama/core/announcements/providers.dart';
import 'package:boorusama/core/app.dart';
import 'package:boorusama/core/app_scope.dart';
import 'package:boorusama/core/bootstrap/boorusama_runtime.dart';
import 'package:boorusama/core/download_manager/providers.dart';
import 'package:boorusama/core/download_manager/src/pages/download_manager_page.dart';
import 'package:boorusama/core/download_manager/types.dart';
import 'package:boorusama/core/images/providers.dart';
import 'package:boorusama/core/posts/details/widgets.dart';
import 'package:boorusama/core/posts/listing/widgets.dart';

import 'app_flow_driver.dart';
import 'app_flow_finders.dart';
import 'fake_booru_backend.dart';
import 'memory_image_cache_manager.dart';
import 'soft_keyboard.dart';

export 'soft_keyboard.dart';

/// Logical size used by the phone-layout journeys.
const kMobileViewport = Size(390, 844);

final class HeadlessAppHarness {
  HeadlessAppHarness._(
    this.tester,
    this.runtime,
    this.booruBackend,
    this.additionalOverrides,
    this.viewportSize,
    this.phone,
    this.loadImages,
  );

  /// Creates a harness bound to [tester], registers its teardown, stubs
  /// platform channels, and mounts the app.
  static Future<HeadlessAppHarness> mount(
    WidgetTester tester, {
    BoorusamaRuntime? runtime,
    BoorusamaRuntime Function(FakeBooruBackend backend)? createRuntime,
    FakeBooruBackend? booruBackend,
    List<Override> additionalOverrides = const [],
    Size? viewportSize,
    TestPhone? phone,
    bool loadImages = false,
  }) async {
    assert(
      runtime == null || createRuntime == null,
      'Provide either runtime or createRuntime, not both.',
    );
    final backend = booruBackend ?? FakeBooruBackend();
    final effectiveRuntime =
        runtime ??
        (createRuntime != null
            ? createRuntime(backend)
            : backend.createRuntime());
    final harness = HeadlessAppHarness._(
      tester,
      effectiveRuntime,
      backend,
      additionalOverrides,
      viewportSize,
      phone,
      loadImages,
    );
    addTearDown(harness.teardown);
    _stubDownloaderChannel(tester);
    await harness.pump();
    return harness;
  }

  /// The downloader configures itself at startup; without a stub that call
  /// fails as soon as a test lets real async work run.
  static void _stubDownloaderChannel(WidgetTester tester) {
    const channel = MethodChannel('com.bbflight.background_downloader');
    final messenger = tester.binding.defaultBinaryMessenger
      ..setMockMethodCallHandler(channel, (_) async => null);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
  }

  final WidgetTester tester;
  final BoorusamaRuntime runtime;
  final FakeBooruBackend booruBackend;
  final List<Override> additionalOverrides;
  final Size? viewportSize;

  /// Common real-widget actions bound to this harness.
  late final driver = AppFlowDriver(
    tester: tester,
    harness: this,
  );

  /// Phone whose on-screen keyboard follows the app's text input.
  final TestPhone? phone;

  /// Lets images finish loading: they are cached in memory instead of on
  /// disk, and real time passes while settling for them to decode, since
  /// both disk writes and decoding happen outside the fake clock. Without
  /// it, an image keeps its placeholder, and any spinner in it, forever.
  /// Only for tests that serve every image from a fake client.
  final bool loadImages;
  SoftKeyboard? _keyboard;
  var _didTearDown = false;

  SoftKeyboard get keyboard =>
      _keyboard ?? (throw StateError('Mount the harness with a phone first'));

  ProviderContainer get container {
    final page = find.byType(DownloadManagerPage);
    final scope = page.evaluate().isNotEmpty
        ? page.first
        : find.byType(BoorusamaCoreApp).first;
    return ProviderScope.containerOf(tester.element(scope));
  }

  T read<T>(ProviderListenable<T> provider) => container.read(provider);

  /// The image cache writes through dart:io, which the in-memory test file
  /// system cannot back, so it gets a real throwaway directory.
  late final _imageCacheDirectory = Directory.systemTemp.createTempSync(
    'boorusama_images_',
  );
  var _didConfigureViewport = false;
  Duration? _previousVisibilityUpdateInterval;

  Future<void> pump() async {
    final size = viewportSize;
    if (size != null) setViewport(size);
    if (phone case final phone? when _keyboard == null) {
      setViewport(phone.size);
      final keyboard = SoftKeyboard(tester, phone)..apply();
      addTearDown(keyboard.reset);
      _keyboard = keyboard;
    }
    final visibilityController = VisibilityDetectorController.instance;
    _previousVisibilityUpdateInterval ??= visibilityController.updateInterval;
    visibilityController.updateInterval = Duration.zero;

    await tester.pumpWidget(
      BoorusamaAppScope(
        runtime: runtime,
        additionalOverrides: [
          appAnnouncementsProvider.overrideWith(
            (ref) => Future.value(const []),
          ),
          defaultImageCacheManagerProvider.overrideWith((ref) {
            final manager = loadImages
                ? MemoryImageCacheManager()
                : DefaultImageCacheManager(
                    cacheRootPathProvider: () =>
                        Future.value(_imageCacheDirectory.path),
                  );
            ref.onDispose(manager.dispose);
            return manager;
          }),
          ...additionalOverrides,
          toastDurationProvider.overrideWithValue(Duration.zero),
        ],
        child: const BoorusamaCoreApp(),
      ),
    );
    await tester.pump();
  }

  Future<void> settle({
    int maxPumps = 20,
    Duration step = const Duration(milliseconds: 50),
  }) async {
    for (var i = 0; i < maxPumps; i++) {
      _keyboard?.sync();
      if (loadImages) await _decodePendingImages(tester);
      await tester.pump(step);
      final keyboardSettled = switch (_keyboard) {
        final keyboard? => keyboard.isShown == tester.testTextInput.isVisible,
        null => true,
      };
      if (!tester.binding.hasScheduledFrame && keyboardSettled) return;
    }
  }

  static Future<void> _decodePendingImages(WidgetTester tester) async {
    if (PaintingBinding.instance.imageCache.pendingImageCount == 0) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
  }

  Future<void> pumpUntilFound(
    Finder finder, {
    int maxPumps = 80,
    Duration step = const Duration(milliseconds: 50),
  }) async {
    await pumpUntil(
      () => finder.evaluate().isNotEmpty,
      description: 'widget $finder',
      maxPumps: maxPumps,
      step: step,
    );
  }

  Future<void> pumpUntil(
    bool Function() condition, {
    int maxPumps = 80,
    Duration step = const Duration(milliseconds: 50),
    String description = 'application state condition',
  }) async {
    for (var i = 0; i < maxPumps; i++) {
      if (condition()) return;
      _keyboard?.sync();
      await tester.pump(step);
    }

    if (condition()) return;
    throw TestFailure(
      'Timed out waiting for $description after $maxPumps pumps. '
      '${_diagnostics(description)}',
    );
  }

  void setViewport(
    Size size, {
    double pixelRatio = 1,
  }) {
    if (!_didConfigureViewport) {
      _didConfigureViewport = true;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    }
    tester.view
      ..devicePixelRatio = pixelRatio
      ..physicalSize = size;
  }

  String _diagnostics(String expected) {
    var route = 'unknown';
    try {
      final navigator = find.byType(Navigator).first;
      route = GoRouter.of(tester.element(navigator))
          .routeInformationProvider
          .value
          .uri
          .toString();
    } on Object catch (_) {}

    final recentRequests = booruBackend.postRequests.reversed
        .take(8)
        .map(
          (request) =>
              '#${request.id} ${request.siteUrl} q="${request.query}" '
              'p=${request.page} ${request.pending ? 'pending' : 'done'} '
              'ids=${request.resultIds} error=${request.error}',
        )
        .toList(growable: false);
    final pendingGates = booruBackend.pendingPostGates
        .where((gate) => !gate.isCompleted)
        .length;
    final taskStatuses = <String>[];
    try {
      final state = read(downloadTaskUpdatesProvider);
      for (final entry in state.tasks.entries) {
        for (final update in entry.value) {
          final status = switch (update) {
            final bg.TaskStatusUpdate update => update.status.name,
            final bg.TaskProgressUpdate update =>
              '${(update.progress * 100).round()}%',
          };
          taskStatuses.add('${entry.key}/${update.task.taskId}:$status');
        }
      }
    } on Object catch (_) {}

    return 'expected=$expected, route=$route, '
        'recentRequests=$recentRequests, pendingGates=$pendingGates, '
        'tasks=$taskStatuses';
  }

  Future<void> waitForListing({int? postId}) async {
    await pumpUntilFound(
      postId != null
          ? postTile(postId)
          : find.byType(SliverPostGridImageGridItem),
    );
    await settle();
  }

  Future<void> openFirstPost() async {
    await pumpUntilFound(find.byType(SliverPostGridImageGridItem));
    await tester.tap(find.byType(SliverPostGridImageGridItem).first);
    await tester.pump();
    await pumpUntilFound(find.byType(PostDetailsPageScaffold));
  }

  void dispose() {
    dismissAllToast();
    booruBackend.cancelPendingPostGates();
  }

  Future<void> teardown() async {
    if (_didTearDown) return;

    dispose();
    await tester.pumpWidget(const SizedBox());
    final visibilityController = VisibilityDetectorController.instance;
    visibilityController.notifyNow();
    await tester.pump();
    final previousInterval = _previousVisibilityUpdateInterval;
    if (previousInterval != null) {
      visibilityController.updateInterval = previousInterval;
    }
    _didTearDown = true;
    if (_imageCacheDirectory.existsSync()) {
      _imageCacheDirectory.deleteSync(recursive: true);
    }
    booruBackend.expectNoUnexpectedPostRequests();
  }
}
