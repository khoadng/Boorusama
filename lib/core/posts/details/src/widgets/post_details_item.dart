// Flutter imports:
import 'package:flutter/foundation.dart';

// Package imports:
import 'package:cache_manager/cache_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../../foundation/display.dart';
import '../../../../../foundation/platform.dart';
import '../../../../boorus/engine/providers.dart';
import '../../../../configs/config/types.dart';
import '../../../../configs/gesture/types.dart';
import '../../../../settings/providers.dart';
import '../../../../videos/player/widgets.dart';
import '../../../../widgets/widgets.dart';
import '../../../details_pageview/widgets.dart';
import '../../../listing/providers.dart';
import '../../../listing/types.dart';
import '../../../post/types.dart';
import '../providers/note_overlay_provider.dart';
import '../types/post_details_swipe_mode.dart';
import 'play_pause_animation_overlay.dart';
import 'post_details_controller.dart';
import 'post_details_page_view_scope.dart';
import 'post_media.dart';
import 'seek_animation_overlay.dart';

class PostDetailsItem<T extends Post> extends ConsumerStatefulWidget {
  const PostDetailsItem({
    required this.index,
    required this.posts,
    required this.transformController,
    required this.isInitPageListenable,
    required this.imageCacheManager,
    required this.detailsController,
    required this.authConfig,
    required this.viewerConfig,
    required this.gestureConfig,
    required this.imageUrlBuilder,
    required this.mediaAspectRatioBuilder,
    required this.videoAspectRatioBuilder,
    super.key,
  });

  final int index;
  final List<T> posts;
  final TransformationController transformController;
  final ValueListenable<bool> isInitPageListenable;
  final ImageCacheManager? imageCacheManager;
  final PostDetailsController<T> detailsController;
  final BooruConfigAuth authConfig;
  final BooruConfigViewer viewerConfig;
  final PostGestureConfig? gestureConfig;
  final String Function(T post) imageUrlBuilder;
  final double? Function(T post) mediaAspectRatioBuilder;
  final double? Function(T post) videoAspectRatioBuilder;

  @override
  ConsumerState<PostDetailsItem<T>> createState() => _PostDetailsItemState<T>();
}

class _PostDetailsItemState<T extends Post>
    extends ConsumerState<PostDetailsItem<T>> {
  final _videoKey = GlobalKey();
  final _pageKeys = <int, GlobalKey>{};

  @override
  Widget build(BuildContext context) {
    final post = widget.posts[widget.index];

    return switch (post.hasPages) {
      true => _buildPages(context, post),
      false => _buildItem(context, post, _videoKey),
    };
  }

  Widget _buildPages(BuildContext context, T post) {
    final controller = widget.detailsController;
    final t = context.t.post.detail.pages;

    final swipeMode = ref.watch(
      imageViewerSettingsProvider.select((value) => value.swipeMode),
    );

    return PostImagesPager(
      controller: PostDetailsPageViewScope.of(context),
      axis: switch ((swipeMode, context.isLargeScreen)) {
        (PostDetailsSwipeMode.vertical, false) => Axis.horizontal,
        _ => Axis.vertical,
      },
      pageCount: post.pageCount,
      selection: controller.selectedPages,
      selectedPage: () => controller.selectedPageOf(post),
      previousTooltip: t.previous,
      nextTooltip: t.next,
      onPageChanged: (index) {
        if (!widget.transformController.value.isIdentity()) {
          widget.transformController.value = Matrix4.identity();
        }
        controller.selectPostPage(post, index);
      },
      itemBuilder: (context, index) => _buildItem(
        context,
        postPageAt(post, index),
        _pageKeys.putIfAbsent(index, GlobalKey.new),
      ),
    );
  }

  Widget _buildItem(BuildContext context, T post, GlobalKey mediaKey) {
    final pageViewController = PostDetailsPageViewScope.of(context);

    final booruRepo = ref.watch(booruRepoProvider(widget.authConfig));
    final gestures = widget.gestureConfig?.fullview;

    void onItemTap() {
      final controller = widget.detailsController;

      if (ref.read(appPlatformProvider).isDesktop) {
        if (controller.currentPost.value.isVideo) {
          if (controller.isVideoPlaying.value) {
            controller.pauseCurrentVideo(showAnimation: true);
          } else {
            controller.playCurrentVideo(showAnimation: true);
          }
        } else {
          if (pageViewController.isExpanded) return;

          pageViewController.toggleOverlay();
        }
      } else {
        if (pageViewController.isExpanded) return;

        pageViewController.toggleOverlay();
      }
    }

    void onVideoDoubleTap(Offset? tapPosition) {
      final renderBox =
          mediaKey.currentContext?.findRenderObject() as RenderBox?;
      if (renderBox == null || tapPosition == null) return;

      widget.detailsController.seekFromDoubleTap(
        tapPosition,
        renderBox.size,
      );
    }

    final initialThumbnailUrl = widget.detailsController.initialThumbnailUrl;
    final initialPlaceholderMedia = initialThumbnailUrl != null
        ? _initialPlaceholderMedia(post, initialThumbnailUrl)
        : null;

    return ValueListenableBuilder(
      valueListenable: pageViewController.sheetState,
      builder: (_, state, _) => GestureDetector(
        // let the user tap the image to toggle overlay
        onTap: onItemTap,
        child: InteractiveViewerExtended(
          key: mediaKey,
          contentSize: Size(post.width, post.height),
          controller: widget.transformController,
          enable: switch (ref.watch(
            noteOverlayProvider((widget.authConfig, post)),
          )) {
            // If the note overlay is shown, disable all interactions to prevent gesture conflicts
            true => false,
            false => switch (state.isExpanded) {
              true => context.isLargeScreen,
              false => true,
            },
          },
          onTransformationChanged: pageViewController.onTransformationChanged,
          onTap: onItemTap,
          onDoubleTap: switch ((
            doubleTap: gestures.canDoubleTap,
            handler: booruRepo?.handlePostGesture,
          )) {
            (doubleTap: true, handler: final h?) => (_) => h(
              ref,
              gestures?.doubleTap,
              post,
            ),
            (doubleTap: false, handler: _) when post.isVideo => (
              details,
            ) => onVideoDoubleTap(details?.localPosition),
            _ => null,
          },
          onLongPress: gestures.canLongPress && booruRepo != null
              ? () => booruRepo.handlePostGesture(
                  ref,
                  gestures?.longPress,
                  post,
                )
              : null,
          child: Stack(
            alignment: Alignment.center,
            children: [
              ValueListenableBuilder(
                valueListenable: widget.isInitPageListenable,
                builder: (_, isInitPage, _) {
                  final details = widget.detailsController;

                  return ListenableBuilder(
                    listenable: switch (post.hasPages) {
                      true => Listenable.merge([
                        details.currentSettledPage,
                        details.selectedPages,
                      ]),
                      false => details.currentSettledPage,
                    },
                    builder: (_, _) {
                      final isPageSettled =
                          details.currentSettledPage.value == widget.index &&
                          details.selectedPageOf(post) == post.pageIndex;

                      return PostMedia<T>(
                        key: ValueKey((post.id, post.pageIndex)),
                        post: post,
                        config: widget.authConfig,
                        viewer: widget.viewerConfig,
                        imageUrlBuilder: widget.imageUrlBuilder,
                        mediaAspectRatioBuilder: widget.mediaAspectRatioBuilder,
                        videoAspectRatioBuilder: widget.videoAspectRatioBuilder,
                        imageCacheManager: widget.imageCacheManager,
                        // This is used to make sure we have a thumbnail to show instead of a black placeholder
                        placeholderMediaBuilder:
                            isInitPage &&
                                initialThumbnailUrl != null &&
                                post.pageIndex == 0
                            ? (_) => initialPlaceholderMedia!
                            : null,
                        controller: pageViewController,
                        isPageSettled: isPageSettled,
                      );
                    },
                  );
                },
              ),
              if (post.isVideo)
                Align(
                  alignment: Alignment.bottomRight,
                  child: state.isExpanded && !context.isLargeScreen
                      ? Padding(
                          padding: const EdgeInsets.all(8),
                          child: Row(
                            children: [
                              // duplicate codes, maybe refactor later
                              PlayPauseButton(
                                isPlaying:
                                    widget.detailsController.isVideoPlaying,
                                onPlayingChanged: (value) {
                                  if (value) {
                                    widget.detailsController.pauseVideo(
                                      post.id,
                                      showAnimation: true,
                                    );
                                  } else if (!value) {
                                    widget.detailsController.playVideo(
                                      post.id,
                                      showAnimation: true,
                                    );
                                  } else {
                                    // do nothing
                                  }
                                },
                              ),
                              const SoundControlButton(
                                padding: EdgeInsets.all(8),
                              ),
                            ],
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              if (post.isVideo)
                SeekAnimationOverlay(
                  controller: widget.detailsController,
                ),
              if (post.isVideo)
                PlayPauseAnimationOverlay(
                  controller: widget.detailsController,
                ),
            ],
          ),
        ),
      ),
    );
  }

  GridThumbnailMedia _initialPlaceholderMedia(
    T post,
    String initialThumbnailUrl,
  ) {
    final generator = ref.watch(
      gridThumbnailUrlGeneratorProvider(widget.authConfig),
    );
    final settings = ref.watch(
      gridThumbnailSettingsProvider(widget.authConfig),
    );
    final media = generator.resolve(post, settings: settings);

    return GridThumbnailMedia(
      url: initialThumbnailUrl,
      aspectRatio: media.aspectRatio,
      placeholderUrl: media.placeholderUrl,
      placeholderAspectRatio: media.placeholderAspectRatio,
      placeholderFit: media.placeholderFit,
    );
  }
}
