// Dart imports:
import 'dart:async';

// Package imports:
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:video_player/video_player.dart';

// Project imports:
import 'package:boorusama/core/videos/engines/src/engines/video_player_booru_player.dart';
import 'package:boorusama/core/videos/engines/types.dart';
import 'package:boorusama/core/videos/lock/types.dart';

class MockVideoPlayerController extends Mock implements VideoPlayerController {}

class MockWakelock extends Mock implements Wakelock {}

// ignore: avoid_implementing_value_types
class FakeVideoPlayerValue extends Fake implements VideoPlayerValue {
  @override
  bool get hasRenderedFirstFrame => false;

  @override
  bool get isInitialized => true;

  @override
  bool get isPlaying => false;

  @override
  bool get isBuffering => false;

  @override
  Duration get position => Duration.zero;

  @override
  Duration get duration => const Duration(seconds: 10);

  @override
  double get aspectRatio => 16 / 9;

  @override
  Size get size => const Size(1920, 1080);
}

const _testSource = StreamingVideoSource('https://example.com/video.mp4');
const _testSource2 = StreamingVideoSource('https://example.com/video2.mp4');

void main() {
  late MockWakelock mockWakelock;

  setUpAll(() {
    registerFallbackValue(_testSource);
    registerFallbackValue(const VideoConfig());
  });

  setUp(() {
    mockWakelock = MockWakelock();
    when(() => mockWakelock.enable()).thenAnswer((_) {});
    when(() => mockWakelock.disable()).thenAnswer((_) {});
  });

  MockVideoPlayerController createMockController({
    Duration disposalDelay = Duration.zero,
    Completer<void>? disposalCompleter,
  }) {
    final controller = MockVideoPlayerController();
    final value = FakeVideoPlayerValue();

    when(() => controller.value).thenReturn(value);
    when(() => controller.initialize()).thenAnswer((_) async {});
    when(() => controller.addListener(any())).thenReturn(null);
    when(() => controller.removeListener(any())).thenReturn(null);
    when(() => controller.dispose()).thenAnswer((_) async {
      if (disposalDelay > Duration.zero) {
        await Future.delayed(disposalDelay);
      }
      disposalCompleter?.complete();
    });

    return controller;
  }

  group('VideoPlayerBooruPlayer switchUrl disposal', () {
    test(
      'old controller disposal completes before switchUrl returns',
      () async {
        // This test verifies that switchUrl waits for old controller disposal
        //
        // EXPECTED BEHAVIOR: switchUrl should not return until old controller
        // is fully disposed to prevent native resource conflicts
        //
        // CURRENT BUG: Uses unawaited((() => oldController.dispose())())
        // which returns immediately without waiting

        final oldControllerDisposalCompleter = Completer<void>();

        final oldController = createMockController(
          disposalDelay: const Duration(milliseconds: 50),
          disposalCompleter: oldControllerDisposalCompleter,
        );
        final newController = createMockController();

        var controllerIndex = 0;
        final controllers = [oldController, newController];

        final player = VideoPlayerBooruPlayer(
          wakelock: mockWakelock,
          controllerFactory: (source, config) => controllers[controllerIndex++],
          skipFvpInit: true,
        );

        // Initialize with first controller
        await player.initialize(_testSource);
        expect(controllerIndex, 1);

        // Switch URL - this should wait for old controller disposal
        await player.switchUrl(_testSource2);

        expect(oldControllerDisposalCompleter.isCompleted, isTrue);
      },
    );
  });
}
