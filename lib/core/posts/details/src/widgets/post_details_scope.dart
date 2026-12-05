// Dart imports:
import 'dart:async';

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
  PostFeed<T> get _feed => widget.feed;
  late List<T> _posts = List.unmodifiable(_feed.posts);

  PageTurnTarget? _turning;
  var _reachedEnd = false;
  var _stepWhenLoaded = false;
  int? _lastPage;

  void _setTurning(PageTurnTarget? value) {
    _turning = value;
    _pageViewController.locked.value = value != null;
  }

  void _onFeedChanged() {
    final next = _feed.posts;
    switch ((_turning, _feed.loadState)) {
      case (_, PostFeedLoadState.loading) || (null, _):
        break;
      case ((:final edge, page: _), _) when next.isNotEmpty:
        _showNewPage(next, edge);
        return;
      case ((:final edge, :final page), PostFeedLoadState.fixed):
        // The page came back empty, so the one we left was the last. Return
        // the grid to it rather than leave it on an empty page.
        _lastPage = page - 1;
        setState(() {
          _setTurning(null);
          _reachedEnd = true;
        });
        switch (edge) {
          case PageEdge.end:
            _feed.goToPreviousPage();
          case PageEdge.start:
            _feed.goToNextPage();
        }
        return;
      case _:
        break;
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
    _pageViewController.slideshowController.resize(next.length);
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
    final index = switch (turnedPast) {
      PageEdge.end => 0,
      PageEdge.start => posts.length - 1,
    };

    setState(() {
      _setTurning(null);
      _posts = List.unmodifiable(posts);
    });
    _pageViewController.slideshowController.resize(posts.length);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _pageViewController.showPage(index);
      _controller
        ..setPage(index)
        ..updateCurrentPost(index)
        ..onPageSettled(index);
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

  void _turnPast(PageEdge edge) {
    final feed = _feed;
    _pageViewController.showOverlay(includeSystemStatus: false);
    setState(() {
      _setTurning((
        edge: edge,
        page: switch (edge) {
          PageEdge.start => feed.page - 1,
          PageEdge.end => feed.page + 1,
        },
      ));
    });
    switch (edge) {
      case PageEdge.start:
        feed.goToPreviousPage();
      case PageEdge.end:
        feed.goToNextPage();
    }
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

  Future<void> _waitForNextPage() {
    final arrived = Completer<void>();
    void onFeedChanged() {
      if (_feed.loadState != PostFeedLoadState.loading &&
          !arrived.isCompleted) {
        arrived.complete();
      }
    }

    _feed.addListener(onFeedChanged);
    return arrived.future
        .timeout(const Duration(seconds: 30), onTimeout: () {})
        .whenComplete(() => _feed.removeListener(onFeedChanged));
  }

  void _loadMoreIfNearEnd() {
    final id = _controller.currentPost.value.id;
    final (
      :index,
      :length,
    ) = switch (_pageViewController.slideshowController.state.value) {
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
        page: switch (edge) {
          PageEdge.start => _feed.page - 1,
          PageEdge.end => _feed.page + 1,
        },
      ),
      onBeforeSlideshowAdvance: (currentPage, nextPage) async {
        if (viewerSettings.slideshowVideoBehavior.isWaitForCompletion) {
          final currentPost = _posts[currentPage];

          if (currentPost.isVideo) {
            await _controller.waitForVideoCompletion(currentPost.id);
          }
        }

        final wrapsAround =
            switch (_pageViewController.slideshowController.state.value) {
              SlideshowRunning(deckPosition: (:final index, :final length)) =>
                index == length - 1,
              _ => currentPage == _posts.length - 1 && nextPage == 0,
            };
        if (wrapsAround && _feed.loadState == PostFeedLoadState.loading) {
          await _waitForNextPage();
        }
      },
    );
    _onCurrentPostChanged();
  }

  @override
  void didUpdateWidget(PostDetailsScope<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.feed != widget.feed) {
      oldWidget.feed.removeListener(_onFeedChanged);
      widget.feed.addListener(_onFeedChanged);
    }
  }

  @override
  void dispose() {
    _feed.removeListener(_onFeedChanged);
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
