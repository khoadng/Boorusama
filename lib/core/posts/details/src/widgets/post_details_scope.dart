// Dart imports:
import 'dart:async';
import 'dart:math';

// Flutter imports:
import 'package:flutter/semantics.dart';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../../foundation/display.dart';
import '../../../../settings/providers.dart';
import '../../../details_pageview/widgets.dart';
import '../../../post/types.dart';
import '../../../slideshow/types.dart';
import '../types/inherited_post.dart';
import '../types/post_details.dart';
import 'post_details_controller.dart';
import 'post_details_page_view_scope.dart';
import 'page_turn_indicator.dart';
import 'post_feed_load_status.dart';

class PostDetailsScope<T extends Post> extends ConsumerStatefulWidget {
  const PostDetailsScope({
    required this.initialIndex,
    required this.initialThumbnailUrl,
    required this.feed,
    required this.dislclaimer,
    required this.child,
    super.key,
  });

  final int initialIndex;
  final String? initialThumbnailUrl;
  final PostFeed<T> feed;
  final String? dislclaimer;
  final Widget child;

  @override
  ConsumerState<PostDetailsScope<T>> createState() =>
      _PostDetailsLayoutSwitcherState<T>();
}

class _PostDetailsLayoutSwitcherState<T extends Post>
    extends ConsumerState<PostDetailsScope<T>> {
  late final PostDetailsController<T> _controller;
  late final PostDetailsPageViewController _pageViewController;
  SlideshowController get _slideshow => _pageViewController.slideshowController;
  PostFeed<T> get _feed => widget.feed;
  late List<T> _posts = List.unmodifiable(_feed.posts);

  PageTurnTarget? _turning;
  var _reachedEnd = false;
  var _stepWhenLoaded = false;
  int? _lastPage;
  int? _slideshowStartPage;
  Completer<void>? _waitingForMore;

  void _onSlideshowChanged() {
    if (_slideshow.isRunning) {
      _slideshowStartPage ??= _feed.page;
    } else {
      _slideshowStartPage = null;
      _finishWait();
    }
  }

  void _finishWait() {
    _waitingForMore?.complete();
    _waitingForMore = null;
  }

  void _setTurning(PageTurnTarget? value) {
    _turning = value;
    _pageViewController.locked.value = value != null;
  }

  void _onFeedChanged() {
    if (_feed.loadState != PostFeedLoadState.loading) _finishWait();
    final next = _feed.posts;
    if (_turning case final target?) {
      if (_feed.loadState != PostFeedLoadState.fixed) return;
      if (next.isEmpty) {
        _onEmptyPage(target);
      } else {
        _showNewPage(next, target.edge);
      }
      return;
    }

    if (_feed.loadState
        case PostFeedLoadState.failed || PostFeedLoadState.exhausted) {
      _stepWhenLoaded = false;
    }

    final id = _controller.currentPost.value.id;
    final index = _posts.indexToFollow(next, id);
    if (index == null) return;

    final previousIndex = _posts.indexWhere((post) => post.id == id);
    final wasLast = previousIndex == _posts.length - 1;
    final step = _stepWhenLoaded && wasLast && index + 1 < next.length;
    if (step) _stepWhenLoaded = false;

    setState(() => _posts = List.unmodifiable(next));
    _slideshow.resize(next.length);
    if (index != previousIndex || step) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        switch ((step, context.isLargeScreen)) {
          case (true, false):
            _pageViewController.animateToPage(index + 1);
          case (true, true):
            _pageViewController.jumpToPage(index + 1);
          case (false, _):
            _pageViewController.showPage(index);
            _controller
              ..setPage(index)
              ..updateCurrentPost(index);
        }
      });
    }
    _loadMoreIfNearEnd();
  }

  void _onEmptyPage(PageTurnTarget target) {
    if (target.edge == PageEdge.end && target.page > target.from) {
      _lastPage = target.from;
    }

    if (_slideshowStartPage case final start?) {
      if (start != target.page) {
        _turnPast(target.edge, page: start);
        return;
      }
      // The starting page itself disappeared while the slideshow was running.
      _pageViewController.stopSlideshow();
    }

    setState(() {
      _setTurning(null);
      _reachedEnd = true;
    });
    if (target.page != target.from) _feed.jumpToPage(target.from);
  }

  void _onStepPastEdge(PageEdge edge) {
    if (edge != PageEdge.end) return;

    switch (_feed.loadState) {
      case PostFeedLoadState.loading:
        _stepWhenLoaded = true;
      case PostFeedLoadState.idle:
        _stepWhenLoaded = true;
        _feed.loadMore();
      case PostFeedLoadState.fixed:
        setState(() => _reachedEnd = true);
      case PostFeedLoadState.failed || PostFeedLoadState.exhausted:
        break;
    }
  }

  void _showNewPage(List<T> posts, PageEdge turnedPast) {
    final index = switch (_slideshow.state.value) {
      SlideshowRunning(direction: SlideshowDirection.random) =>
        Random().nextInt(posts.length),
      _ => turnedPast == PageEdge.end ? 0 : posts.length - 1,
    };

    setState(() {
      _setTurning(null);
      _posts = List.unmodifiable(posts);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _pageViewController.showPage(index);
      _controller
        ..setPage(index)
        ..updateCurrentPost(index)
        ..onPageSettled(index);
      _slideshow.replaceSlides(index, posts.length);
    });
  }

  bool _canTurnPast(PageEdge edge) =>
      _turning == null &&
      _feed.loadState == PostFeedLoadState.fixed &&
      switch (edge) {
        PageEdge.start => _feed.canGoToPreviousPage,
        PageEdge.end =>
          _feed.canGoToNextPage &&
              switch (_lastPage) {
                final last? => _feed.page < last,
                null => true,
              },
      };

  int _pagePast(PageEdge edge) => switch (edge) {
    PageEdge.start => _feed.page - 1,
    PageEdge.end => _feed.page + 1,
  };

  void _turnPast(PageEdge edge, {int? page}) {
    if (_slideshow.isRunning) {
      _slideshow.hold();
    } else {
      _pageViewController.showOverlay(includeSystemStatus: false);
    }
    final target = (
      edge: edge,
      from: _turning?.from ?? _feed.page,
      page: page ?? _pagePast(edge),
    );
    setState(() => _setTurning(target));
    _feed.jumpToPage(target.page);
  }

  Map<CustomSemanticsAction, VoidCallback> _pageTurnActions(T post) {
    final t = context.t.infinite_scroll;
    return {
      if (_posts.lastOrNull?.id == post.id && _canTurnPast(PageEdge.end))
        CustomSemanticsAction(label: t.next_page): () =>
            _turnPast(PageEdge.end),
      if (_posts.firstOrNull?.id == post.id && _canTurnPast(PageEdge.start))
        CustomSemanticsAction(label: t.previous_page): () =>
            _turnPast(PageEdge.start),
    };
  }

  void _onCurrentPostChanged() {
    if (_reachedEnd) setState(() => _reachedEnd = false);
    if (_posts.lastOrNull?.id != _controller.currentPost.value.id) {
      _stepWhenLoaded = false;
    }
    _feed.focusedPostId.value = _controller.currentPost.value.id;
    _loadMoreIfNearEnd();
  }

  Future<void> _beforeSlideshowAdvance(int currentPage, int _) async {
    final post = _posts[currentPage];
    if (post.isVideo &&
        ref
            .read(imageViewerSettingsProvider)
            .slideshowVideoBehavior
            .isWaitForCompletion) {
      final slide = _slideshow.slideNumber;
      await _controller.waitForVideoCompletion(post.id);
      if (!mounted || slide != _slideshow.slideNumber) return;
    }

    final state = _slideshow.state.value;
    if (state is! SlideshowRunning || !state.isLastSlide) return;

    final edge = switch (state.direction) {
      SlideshowDirection.backward => PageEdge.start,
      SlideshowDirection.forward || SlideshowDirection.random => PageEdge.end,
    };
    if (_canTurnPast(edge)) {
      _turnPast(edge);
    } else if (_slideshowStartPage case final start?
        when _feed.loadState == PostFeedLoadState.fixed &&
            start != _feed.page) {
      _turnPast(edge, page: start);
    } else if (edge == PageEdge.end &&
        _feed.loadState == PostFeedLoadState.loading) {
      final arrived = _waitingForMore ??= Completer<void>();
      await arrived.future.timeout(
        const Duration(seconds: 30),
        onTimeout: () {},
      );
    }
  }

  void _loadMoreIfNearEnd() {
    final id = _controller.currentPost.value.id;
    final (
      :index,
      :length,
    ) = switch (_slideshow.state.value) {
      SlideshowRunning(:final deckPosition?) => deckPosition,
      _ => (
        index: _posts.indexWhere((post) => post.id == id),
        length: _posts.length,
      ),
    };
    _feed.loadMoreNear(index: index, length: length);
  }

  @override
  void initState() {
    super.initState();
    _feed.addListener(_onFeedChanged);

    final initialPage = widget.initialIndex;
    final settings = ref.read(settingsProvider);
    final viewerSettings = ref.read(imageViewerSettingsProvider);

    final reduceAnimations = settings.reduceAnimations;
    final hideOverlay = viewerSettings.postDetailsOverlayInitialState.isHide;
    final slideshowOptions = toSlideShowOptions(viewerSettings);
    final hoverToControlOverlay = _posts[initialPage].isVideo;

    _controller = PostDetailsController<T>(
      initialPage: initialPage,
      initialThumbnailUrl: widget.initialThumbnailUrl,
      posts: () => _posts,
      dislclaimer: widget.dislclaimer,
      autoPlayVideos: viewerSettings.autoPlayVideos,
      doubleTapSeekDuration: viewerSettings.doubleTapSeekDuration,
    )..currentPost.addListener(_onCurrentPostChanged);

    _pageViewController = PostDetailsPageViewController(
      initialPage: initialPage,
      initialHideOverlay: hideOverlay,
      slideshowOptions: slideshowOptions,
      hoverToControlOverlay: hoverToControlOverlay,
      checkIfLargeScreen: () => context.isLargeScreen,
      totalPage: () => _posts.length,
      disableAnimation: reduceAnimations,
      canTurnPastEdge: _canTurnPast,
      onTurnPastEdge: _turnPast,
      onStepPastEdge: _onStepPastEdge,
      edgeTurnLabel: (edge) => context.t.infinite_scroll.page_label(
        page: _pagePast(edge),
      ),
      onBeforeSlideshowAdvance: _beforeSlideshowAdvance,
    );
    _slideshow.state.addListener(_onSlideshowChanged);
    _onCurrentPostChanged();
  }

  @override
  void didUpdateWidget(PostDetailsScope<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.feed != widget.feed) {
      _finishWait();
      oldWidget.feed.removeListener(_onFeedChanged);
      widget.feed.addListener(_onFeedChanged);
    }
  }

  @override
  void dispose() {
    _feed.removeListener(_onFeedChanged);
    _slideshow.state.removeListener(_onSlideshowChanged);
    _finishWait();
    _controller.dispose();
    _pageViewController.dispose();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PostDetailsPageViewScope(
      controller: _pageViewController,
      child: PostDetails(
        data: PostDetailsData(
          posts: _posts,
          controller: _controller,
        ),
        child: Stack(
          fit: StackFit.passthrough,
          children: [
            ListenableBuilder(
              listenable: Listenable.merge([
                _feed,
                _controller.currentPost,
              ]),
              builder: (context, child) => Semantics(
                customSemanticsActions: _pageTurnActions(
                  _controller.currentPost.value,
                ),
                child: child,
              ),
              child: CurrentPostScope(
                post: _controller.currentPost,
                child: widget.child,
              ),
            ),
            if (_turning == null)
              PostFeedLoadStatus(
                feed: _feed,
                currentPost: _controller.currentPost,
                isLast: (post) => _posts.lastOrNull?.id == post.id,
                reachedEnd: _reachedEnd,
              ),
            PageTurnIndicator(
              feed: _feed,
              controller: _pageViewController,
              turning: _turning,
            ),
          ],
        ),
      ),
    );
  }
}

class CurrentPostScope<T extends Post> extends StatelessWidget {
  const CurrentPostScope({
    required this.post,
    required this.child,
    super.key,
  });

  final ValueNotifier<T> post;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: post,
      builder: (context, post, _) => InheritedPost<T>(
        post: post,
        child: child,
      ),
    );
  }
}
