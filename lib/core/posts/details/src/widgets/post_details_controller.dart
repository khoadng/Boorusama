// Dart imports:
import 'dart:async';

// Package imports:
import 'package:foundation/foundation.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../videos/engines/types.dart';
import '../../../../videos/player/types.dart';
import '../../../post/types.dart';

const kSeekAnimationDuration = Duration(milliseconds: 400);
const kPlayPauseAnimationDuration = Duration(milliseconds: 700);

enum SeekDirection { forward, backward }

enum PlayPauseAction { play, pause }

class PostDetailsController<T extends Post> extends ChangeNotifier {
  PostDetailsController({
    required int initialPage,
    required List<T> Function() posts,
    required this.initialThumbnailUrl,
    required this.dislclaimer,
    required this.autoPlayVideos,
    required this.doubleTapSeekDuration,
  }) : currentPage = ValueNotifier(initialPage),
       _initialPage = initialPage,
       _posts = posts,
       currentPost = ValueNotifier(posts()[initialPage]),
       selectedPages = ValueNotifier(const {}),
       _playback = VideoPlaybackManager(),
       currentSettledPage = ValueNotifier(null);
  final List<T> Function() _posts;
  List<T> get posts => _posts();
  final int _initialPage;
  final String? initialThumbnailUrl;
  final String? dislclaimer;
  final int doubleTapSeekDuration;
  final bool autoPlayVideos;
  // A pause keeps the player alive. Leaving the page requires a fresh Play.
  final manuallyStartedVideo = ValueNotifier<int?>(null);

  late ValueNotifier<int?> currentSettledPage;
  late ValueNotifier<int> currentPage;
  late ValueNotifier<T> currentPost;
  final ValueNotifier<Map<int, int>> selectedPages;
  final VideoPlaybackManager _playback;

  int get initialPage =>
      currentPage.value != _initialPage ? currentPage.value : _initialPage;

  void setPage(int page) {
    currentPage.value = page;
  }

  void updateCurrentPost(int page) {
    final post = switch (posts.getOrNull(page)) {
      final p? => resolvePage(p),
      null => null,
    };
    if (post != null && currentPost.value != post) {
      currentPost.value = post;
    }
  }

  T resolvePage(T post) => postPageAt(post, selectedPageOf(post));

  int selectedPageOf(Post post) => selectedPages.value[post.id] ?? 0;

  void selectPostPage(T post, int index) {
    if (!post.hasPages) return;

    final page = index.clamp(0, post.pageCount - 1);
    if (selectedPageOf(post) != page) {
      if (post.id == _settledPostId) {
        _onMediaChanged(postPageAt(post, page));
      }
      selectedPages.value = {...selectedPages.value, post.id: page};
    }

    if (posts.getOrNull(currentPage.value)?.id == post.id) {
      currentPost.value = postPageAt(post, page);
    }
  }

  void stepPostPage(int delta) => switch (posts.getOrNull(currentPage.value)) {
    final post? when post.hasPages => selectPostPage(
      post,
      selectedPageOf(post) + delta,
    ),
    _ => null,
  };

  int? _settledPostId;

  void onPageSettled(int page) {
    final post = posts.getOrNull(page);
    // A page turn can land a different post at the same index.
    if (page == currentSettledPage.value && post?.id == _settledPostId) return;

    currentSettledPage.value = page;
    _settledPostId = post?.id;
    _onMediaChanged(post == null ? null : resolvePage(post));
  }

  void _onMediaChanged(T? post) {
    _playback.resetProgress();
    if (!autoPlayVideos) {
      manuallyStartedVideo.value = null;
      _playback.isVideoPlaying.value = false;
      return;
    }
    if (post != null && post.isVideo) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_settledPostId == post.id &&
            selectedPageOf(post) == post.pageIndex) {
          playVideo(post.id);
        }
      });
    }
  }

  final _seekDirection = ValueNotifier<SeekDirection?>(null);
  final _playPauseAction = ValueNotifier<PlayPauseAction?>(null);

  ValueNotifier<VideoProgress> get videoProgress => _playback.videoProgress;
  ValueNotifier<bool> get isVideoPlaying => _playback.isVideoPlaying;
  ValueNotifier<SeekDirection?> get seekDirection => _seekDirection;
  ValueNotifier<PlayPauseAction?> get playPauseAction => _playPauseAction;
  Stream<VideoProgress> get seekStream => _playback.seekStream;

  void onCurrentPositionChanged(double current, double total, String id) {
    if (posts.getOrNull(currentSettledPage.value ?? -1)?.id
        case final currentId? when currentId.toString() == id) {
      _playback.updateProgress(current, total, currentId);
    }
  }

  void onVideoSeekTo(Duration position, int id) {
    _playback.seekVideo(position, id);
  }

  Future<void> playVideo(
    int id, {
    bool showAnimation = false,
  }) async {
    if (!autoPlayVideos) {
      if (id != _settledPostId || !currentPost.value.isVideo) return;
      manuallyStartedVideo.value = id;
    }
    if (currentPost.value.id == id && showAnimation) {
      _showPlayPauseAnimation(PlayPauseAction.play);
    }
    await _playback.playVideo(id);
  }

  Future<void> playCurrentVideo({
    bool showAnimation = false,
  }) {
    final post = currentPost.value;

    return playVideo(
      post.id,
      showAnimation: showAnimation,
    );
  }

  Future<void> pauseCurrentVideo({
    bool showAnimation = false,
  }) {
    final post = currentPost.value;

    return pauseVideo(
      post.id,
      showAnimation: showAnimation,
    );
  }

  Future<void> toggleCurrentVideo({
    bool showAnimation = false,
  }) async {
    if (!currentPost.value.isVideo) return;

    return isVideoPlaying.value
        ? pauseCurrentVideo(showAnimation: showAnimation)
        : playCurrentVideo(showAnimation: showAnimation);
  }

  Future<void> setCurrentVideoPlaying(
    bool playing, {
    bool showAnimation = false,
  }) async {
    if (isVideoPlaying.value == playing) return;

    return toggleCurrentVideo(showAnimation: showAnimation);
  }

  Future<void> pauseVideo(
    int id, {
    bool showAnimation = false,
  }) async {
    if (currentPost.value.id == id && showAnimation) {
      _showPlayPauseAnimation(PlayPauseAction.pause);
    }
    await _playback.pauseVideo(id);
  }

  Future<void> seekFromDoubleTap(Offset tapPosition, Size viewport) async {
    final post = currentPost.value;
    if (!post.isVideo) return;

    final width = viewport.width;
    final leftBoundary = width * 0.5;

    final direction = switch (tapPosition.dx) {
      final x when x < leftBoundary => SeekDirection.backward,
      final x when x >= leftBoundary => SeekDirection.forward,
      _ => null,
    };

    if (direction != null) {
      final isForward = direction == SeekDirection.forward;
      final seekPosition = _playback.seekVideoByDirection(
        post.id,
        isForward,
        Duration(seconds: post.duration.round()),
        doubleTapSeekDuration,
      );

      if (seekPosition != null) {
        _showSeekAnimation(direction);
      }
    }
  }

  void _showSeekAnimation(SeekDirection direction) {
    _seekDirection.value = direction;

    Timer(kSeekAnimationDuration, () {
      if (_seekDirection.value == direction) {
        _seekDirection.value = null;
      }
    });
  }

  void _showPlayPauseAnimation(PlayPauseAction action) {
    _playPauseAction.value = action;

    Timer(kPlayPauseAnimationDuration, () {
      if (_playPauseAction.value == action) {
        _playPauseAction.value = null;
      }
    });
  }

  void onBooruVideoPlayerCreated(BooruPlayer player, int id) {
    _playback.registerPlayer(player, id);
  }

  void onBooruVideoPlayerDisposed(int id) {
    _playback.unregisterPlayer(id);
  }

  Future<void> waitForVideoCompletion(int id) async {
    final player = _playback.getPlayer(id);
    if (player == null) return;

    return player.waitForCompletion();
  }

  @override
  void dispose() {
    _settledPostId = null;
    manuallyStartedVideo.dispose();
    _playback.dispose();
    _seekDirection.dispose();
    _playPauseAction.dispose();

    currentPage.dispose();
    currentPost.dispose();
    selectedPages.dispose();
    currentSettledPage.dispose();

    super.dispose();
  }
}
