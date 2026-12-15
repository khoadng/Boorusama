// Dart imports:
import 'dart:math';

// Project imports:
import 'slideshow_direction.dart';
import 'slideshow_options.dart';

sealed class SlideshowState {
  const SlideshowState();

  const factory SlideshowState.idle() = SlideshowIdle;

  factory SlideshowState.running({
    required int currentPage,
    required int totalPages,
    required SlideshowDirection direction,
    List<int>? randomSequence,
    int randomIndex,
  }) = SlideshowRunning;

  const factory SlideshowState.paused({
    required int currentPage,
    required int totalPages,
    List<int>? randomSequence,
    int randomIndex,
  }) = SlideshowPaused;

  bool get isRunning => switch (this) {
    SlideshowRunning() => true,
    _ => false,
  };

  bool get isPaused => switch (this) {
    SlideshowPaused() => true,
    _ => false,
  };

  bool get isIdle => switch (this) {
    SlideshowIdle() => true,
    _ => false,
  };

  int get currentPage => switch (this) {
    SlideshowRunning(:final currentPage) => currentPage,
    SlideshowPaused(:final currentPage) => currentPage,
    _ => 0,
  };
}

final class SlideshowIdle extends SlideshowState {
  const SlideshowIdle();
}

final class SlideshowRunning extends SlideshowState {
  SlideshowRunning({
    required this.currentPage,
    required this.totalPages,
    required this.direction,
    this.randomSequence,
    this.randomIndex = 0,
  });

  factory SlideshowRunning.initial({
    required int startPage,
    required int totalPages,
    required SlideshowDirection direction,
  }) {
    return SlideshowRunning(
      currentPage: startPage,
      totalPages: totalPages,
      direction: direction,
      randomSequence: direction == SlideshowDirection.random
          ? _generateRandomSequence(totalPages, startPage: startPage)
          : null,
    );
  }

  @override
  final int currentPage;
  final int totalPages;
  final SlideshowDirection direction;
  final List<int>? randomSequence;
  final int randomIndex;

  bool get isLastSlide => switch (direction) {
    SlideshowDirection.forward => currentPage == totalPages - 1,
    SlideshowDirection.backward => currentPage == 0,
    SlideshowDirection.random => randomIndex == totalPages - 1,
  };

  ({int index, int length})? get deckPosition =>
      switch ((direction, randomSequence)) {
        (SlideshowDirection.random, final sequence?) => (
          index: randomIndex,
          length: sequence.length,
        ),
        _ => null,
      };

  // The start page leads the deck, so a full cycle ends at the deck's end and
  // pages appended later come right after every loaded page was shown once.
  static List<int> _generateRandomSequence(
    int totalPages, {
    required int startPage,
  }) => [
    if (startPage >= 0 && startPage < totalPages) startPage,
    ...[
      for (var page = 0; page < totalPages; page++)
        if (page != startPage) page,
    ]..shuffle(),
  ];

  SlideshowRunning advance() {
    final nextPage = _calculateNextPage();
    final newRandomIndex = direction == SlideshowDirection.random
        ? (randomIndex + 1) % (randomSequence?.length ?? 1)
        : randomIndex;

    return SlideshowRunning(
      currentPage: nextPage,
      totalPages: totalPages,
      direction: direction,
      randomSequence: randomSequence,
      randomIndex: newRandomIndex,
    );
  }

  int _calculateNextPage() {
    return switch (direction) {
      SlideshowDirection.forward => (currentPage + 1) % totalPages,
      SlideshowDirection.backward => (currentPage - 1) % totalPages,
      SlideshowDirection.random => _calculateRandomNextPage(),
    };
  }

  int _calculateRandomNextPage() {
    final sequence = randomSequence;
    if (sequence == null) return currentPage;

    final nextIndex = (randomIndex + 1) % sequence.length;
    return sequence[nextIndex];
  }

  bool shouldSkipAnimation(SlideshowOptions options) {
    // Always skip animation in random mode to avoid page-flipping effect
    if (direction == SlideshowDirection.random) return true;

    // Skip animation for duration less than 1 second
    if (options.duration.inSeconds < 1) return true;

    return options.skipTransition;
  }

  SlideshowRunning resize(int totalPages) {
    if (totalPages == this.totalPages || totalPages <= 0) return this;

    final page = min(currentPage, totalPages - 1);
    final sequence = _resizeSequence(
      randomSequence,
      from: this.totalPages,
      to: totalPages,
    );

    return SlideshowRunning(
      currentPage: page,
      totalPages: totalPages,
      direction: direction,
      randomSequence: sequence,
      randomIndex: _indexIn(sequence, page, fallback: randomIndex),
    );
  }

  SlideshowPaused pause() {
    return SlideshowPaused(
      currentPage: currentPage,
      totalPages: totalPages,
      randomSequence: randomSequence,
      randomIndex: randomIndex,
    );
  }
}

final class SlideshowPaused extends SlideshowState {
  const SlideshowPaused({
    required this.currentPage,
    required this.totalPages,
    this.randomSequence,
    this.randomIndex = 0,
  });

  @override
  final int currentPage;
  final int totalPages;
  final List<int>? randomSequence;
  final int randomIndex;

  SlideshowPaused resize(int totalPages) {
    if (totalPages == this.totalPages || totalPages <= 0) return this;

    final page = min(currentPage, totalPages - 1);
    final sequence = _resizeSequence(
      randomSequence,
      from: this.totalPages,
      to: totalPages,
    );

    return SlideshowPaused(
      currentPage: page,
      totalPages: totalPages,
      randomSequence: sequence,
      randomIndex: _indexIn(sequence, page, fallback: randomIndex),
    );
  }

  SlideshowRunning resume(SlideshowDirection direction) {
    return SlideshowRunning(
      currentPage: currentPage,
      totalPages: totalPages,
      direction: direction,
      randomSequence: randomSequence,
      randomIndex: randomIndex,
    );
  }
}

List<int>? _resizeSequence(
  List<int>? sequence, {
  required int from,
  required int to,
}) => switch (sequence) {
  null => null,
  final sequence => [
    for (final page in sequence)
      if (page < to) page,
    ...[for (var page = from; page < to; page++) page]..shuffle(),
  ],
};

int _indexIn(List<int>? sequence, int page, {required int fallback}) =>
    switch (sequence?.indexOf(page)) {
      null || -1 => fallback,
      final index => index,
    };
