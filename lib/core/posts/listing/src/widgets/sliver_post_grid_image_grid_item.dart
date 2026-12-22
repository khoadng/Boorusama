// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:foundation/foundation.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:selection_mode/selection_mode.dart';

// Project imports:
import '../../../../bookmarks/providers.dart';
import '../../../../boorus/engine/providers.dart';
import '../../../../configs/config/providers.dart';
import '../../../../configs/gesture/types.dart';
import '../../../../configs/listing/providers.dart';
import '../../../../configs/listing/types.dart';
import '../../../../settings/providers.dart';
import '../../../../themes/theme/types.dart';
import '../../../post/tags.dart';
import '../../../post/types.dart';
import '../../../post/widgets.dart';
import '../types/image_list_type.dart';

class BlockOverlayItem {
  const BlockOverlayItem({
    required this.overlay,
    this.onTap,
  });

  final VoidCallback? onTap;
  final Widget overlay;
}

class SliverPostGridImageGridItem<T extends Post> extends ConsumerWidget {
  const SliverPostGridImageGridItem({
    required this.post,
    required this.index,
    required this.quickActionButton,
    required this.autoScrollOptions,
    required this.onTap,
    required this.image,
    required this.score,
    required this.multiSelectEnabled,
    super.key,
    this.blockOverlay,
    this.leadingIcons,
    this.showBookmarkIndicator = true,
  });

  final T post;
  final int index;
  final Widget? quickActionButton;
  final AutoScrollOptions? autoScrollOptions;
  final VoidCallback? onTap;
  final Widget image;
  final int? score;
  final BlockOverlayItem? blockOverlay;
  final bool multiSelectEnabled;
  final List<Widget>? leadingIcons;
  final bool showBookmarkIndicator;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final overlay = blockOverlay;
    final hideOverlay = multiSelectEnabled;

    final auth = ref.watchConfigAuth;
    final booruRepo = ref.watch(booruRepoProvider(auth));
    final gestures = ref.watchPostGestures?.preview;

    final imageBorderRadius = ref.watch(
      imageListingSettingsProvider.select(
        (value) => value.imageBorderRadius,
      ),
    );

    final showScoresInGrid = ref.watch(
      imageListingSettingsProvider.select(
        (value) => value.showScoresInGrid,
      ),
    );

    final scoreWidget = showScoresInGrid
        ? score.toOption().fold(
            () => null,
            (s) => s == 0 ? null : ImageScoreWidget(score: s),
          )
        : null;

    final imageListType = ref.watch(
      imageListingSettingsProvider.select((v) => v.imageListType),
    );

    final isBookmarked =
        showBookmarkIndicator &&
        ref.watch(
          imageListingSettingsProvider.select(
            (value) => value.markBookmarkedPosts,
          ),
        ) &&
        ref.watch(
          bookmarkProvider.select(
            (state) =>
                state.valueOrNull?.isBookmarked(post, auth.booruIdHint) ??
                false,
          ),
        );

    final hasBookmarkButton =
        quickActionButton != null &&
        ref.watch(
          thumbnailActionsProvider.select(
            (value) => value.actions.contains(ThumbnailAction.bookmark),
          ),
        );

    return GestureDetector(
      onLongPress: gestures.canLongPress && booruRepo != null
          ? () => booruRepo.handlePostGesture(
              ref,
              gestures?.longPress,
              post,
            )
          : null,
      child: Stack(
        children: [
          ImageGridItem(
            leadingIcons: [
              ...?leadingIcons,
              if (isBookmarked && !hasBookmarkButton)
                ImageOverlayIcon(
                  icon: KurumiIcons.bookmark.data,
                  color: context.colors.upvoteColor,
                  fill: 1,
                ),
            ],
            borderRadius: BorderRadius.circular(imageBorderRadius),
            isGif: post.isGif,
            isAI: post.isAI,
            pageCount: post.pageCount,
            hideOverlay: hideOverlay,
            quickActionButton: quickActionButton,
            autoScrollOptions: autoScrollOptions,
            splashColor: multiSelectEnabled ? Colors.transparent : null,
            onTap: multiSelectEnabled
                ? () {
                    SelectionMode.of(context).toggleItem(index);
                  }
                : () {
                    if (gestures.canTap && booruRepo != null) {
                      booruRepo.handlePostGesture(
                        ref,
                        gestures?.tap,
                        post,
                      );
                    } else {
                      onTap?.call();
                    }
                  },
            image: image,
            isAnimated: post.isAnimated,
            isTranslated: post.isTranslated,
            hasComments: post.hasComment,
            hasParentOrChildren: post.hasParentOrChildren,
            hasSound: post.hasSound,
            duration: post.duration,
            scoreWidget: scoreWidget,
          ),
          if (overlay != null) ...[
            Positioned.fill(
              child: InkWell(
                highlightColor: Colors.transparent,
                splashFactory: FasterInkSplash.splashFactory,
                splashColor: Colors.black38,
                onTap: blockOverlay?.onTap,
              ),
            ),
            if (imageListType == ImageListType.masonry)
              Positioned.fill(
                child: Center(
                  child: overlay.overlay,
                ),
              )
            else
              Align(
                child: overlay.overlay,
              ),
          ],
        ],
      ),
    );
  }
}
