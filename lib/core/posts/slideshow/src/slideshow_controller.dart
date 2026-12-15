// Dart imports:
import 'dart:async';

// Flutter imports:
import 'package:flutter/foundation.dart' show ValueListenable, ValueNotifier;

// Package imports:
import 'package:kurumi/material.dart';

// Project imports:
import 'slideshow_options.dart';
import 'slideshow_state.dart';

const kDefaultAutoSlideDuration = Duration(seconds: 5);

typedef SlideshowAdvanceCallback = Future<void> Function(
  int currentPage,
  int nextPage,
);

typedef SlideshowNavigateCallback = Future<void> Function(
  int targetPage,
  bool skipAnimation,
);

typedef TimerFactory = Timer Function(
  Duration duration,
  void Function() callback,
);

SlideshowNavigateCallback createDefaultSlideshowNavigateCallback(
  PageController pageController,
) {
  return (targetPage, skipAnimation) async {
    if (skipAnimation) {
      pageController.jumpToPage(targetPage);
    } else {
      // if last page, just jump to first page without animation
      if (targetPage == 0) {
        pageController.jumpToPage(0);
      } else {
        await pageController.animateToPage(
          targetPage,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeIn,
        );
      }
    }
  };
}

class SlideshowController {
  SlideshowController({
    required this.onNavigateToPage,
    this.options = const SlideshowOptions(),
    this.onBeforeAdvance,
    TimerFactory? createTimer,
  }) : _state = ValueNotifier(const SlideshowState.idle()),
       _createTimer = createTimer ?? Timer.new;

  final SlideshowAdvanceCallback? onBeforeAdvance;
  final SlideshowNavigateCallback onNavigateToPage;
  final TimerFactory _createTimer;
  SlideshowOptions options;

  final ValueNotifier<SlideshowState> _state;
  Timer? _timer;
  var _slideNumber = 0;

  ValueListenable<SlideshowState> get state => _state;
  bool get isRunning => _state.value.isRunning;

  // A new slide can occupy the same index on a different results page.
  int get slideNumber => _slideNumber;

  void start(int startPage, int totalPages) {
    if (isRunning) return;
    _setSlides(startPage, totalPages, play: true);
  }

  void replaceSlides(int startPage, int totalPages) {
    if (_state.value.isIdle) return;
    _setSlides(startPage, totalPages, play: isRunning);
  }

  void _setSlides(int startPage, int totalPages, {required bool play}) {
    hold();
    final slides = SlideshowRunning.initial(
      startPage: startPage,
      totalPages: totalPages,
      direction: options.direction,
    );
    if (play) {
      _showSlide(slides);
      _scheduleNextAdvance();
    } else {
      _state.value = slides.pause();
    }
  }

  // Keep slideshow mode active while the viewer loads a replacement page.
  void hold() {
    _timer?.cancel();
    _timer = null;
  }

  void stop() {
    switch (_state.value) {
      case SlideshowRunning() && final running:
        hold();
        _state.value = running.pause();
      case SlideshowIdle() || SlideshowPaused():
        return;
    }
  }

  void resume() {
    switch (_state.value) {
      case SlideshowPaused() && final paused:
        _showSlide(paused.resume(options.direction));
        _scheduleNextAdvance();
      case SlideshowIdle() || SlideshowRunning():
        return;
    }
  }

  void resize(int totalPages) {
    switch (_state.value) {
      case SlideshowRunning() && final running:
        _state.value = running.resize(totalPages);
      case SlideshowPaused() && final paused:
        _state.value = paused.resize(totalPages);
      case SlideshowIdle():
        return;
    }
  }

  void dispose() {
    hold();
    _state.dispose();
  }

  void _scheduleNextAdvance() {
    _timer = _createTimer(options.duration, _advance);
  }

  Future<void> _advance() async {
    final timer = _timer;
    final running = _state.value;
    if (timer == null || running is! SlideshowRunning) return;

    await onBeforeAdvance?.call(
      running.currentPage,
      running.advance().currentPage,
    );

    // A page turn or a stop cancels this advance. Appending posts only
    // resizes the current slideshow, so advance using its latest count.
    if (_timer != timer) return;
    final latest = _state.value;
    if (latest is! SlideshowRunning) return;

    final next = latest.advance();
    _showSlide(next);
    await onNavigateToPage(
      next.currentPage,
      latest.shouldSkipAnimation(options),
    );
    if (_timer == timer) _scheduleNextAdvance();
  }

  void _showSlide(SlideshowRunning slide) {
    _slideNumber++;
    _state.value = slide;
  }
}
