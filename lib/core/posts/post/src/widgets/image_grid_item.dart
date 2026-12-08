// Package imports:
import 'package:intl/intl.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:scroll_to_index/scroll_to_index.dart';

// Project imports:
import '../../../../themes/theme/types.dart';
import '../../../../videos/player/widgets.dart';
import '../../../../widgets/widgets.dart';
import 'image_overlay_icon.dart';

class AutoScrollOptions {
  const AutoScrollOptions({
    required this.controller,
    required this.index,
  });

  final AutoScrollController controller;
  final int index;
}

class ImageGridItem extends StatelessWidget {
  const ImageGridItem({
    required this.image,
    super.key,
    this.onTap,
    this.isAnimated,
    this.hasComments,
    this.hasParentOrChildren,
    this.isTranslated,
    this.autoScrollOptions,
    this.hideOverlay = false,
    this.duration,
    this.hasSound,
    this.scoreWidget,
    this.isAI = false,
    this.isGif = false,
    this.pageCount = 1,
    this.quickActionButton,
    this.borderRadius,
    this.leadingIcons,
    this.splashColor,
  });

  final AutoScrollOptions? autoScrollOptions;
  final void Function()? onTap;
  final Widget image;

  final bool? isAnimated;
  final bool? hasComments;
  final bool? hasParentOrChildren;
  final bool? isTranslated;
  final bool hideOverlay;
  final double? duration;
  final bool? hasSound;
  final Widget? scoreWidget;
  final bool isAI;
  final bool isGif;
  final int pageCount;
  final Widget? quickActionButton;
  final BorderRadius? borderRadius;
  final List<Widget>? leadingIcons;
  final Color? splashColor;

  @override
  Widget build(BuildContext context) {
    return ConditionalParentWidget(
      condition: autoScrollOptions != null,
      conditionalBuilder: (child) => AutoScrollTag(
        index: autoScrollOptions!.index,
        controller: autoScrollOptions!.controller,
        key: ValueKey(autoScrollOptions!.index),
        child: child,
      ),
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            _buildImage(context),
            Positioned.fill(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(top: 1, left: 1),
                    child: _buildOverlayIcon(context),
                  ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: LayoutBuilder(
                        builder: (context, constraints) => Row(
                          children: [
                            if (scoreWidget != null)
                              ConstrainedBox(
                                constraints: BoxConstraints(
                                  maxWidth: constraints.maxWidth,
                                ),
                                child: Align(
                                  widthFactor: 1,
                                  alignment: Alignment.bottomLeft,
                                  child: scoreWidget,
                                ),
                              ),
                            Expanded(
                              child: Padding(
                                padding: EdgeInsets.only(
                                  left: scoreWidget == null ? 0 : 4,
                                ),
                                child: Align(
                                  alignment: Alignment.bottomRight,
                                  child: hideOverlay ? null : quickActionButton,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverlayIcon(BuildContext context) {
    final duration = this.duration;

    return IgnorePointer(
      child: Padding(
        padding: const EdgeInsets.all(2),
        child: Wrap(
          spacing: 1,
          children: [
            ...?leadingIcons,
            if (pageCount > 1) _PageCountBadge(count: pageCount),
            if (isGif)
              ImageOverlayIcon(
                icon: KurumiIcons.gif.data,
                size: 24,
              )
            else if (isAnimated ?? false)
              if (duration == null || duration < 0)
                ImageOverlayIcon(
                  icon: KurumiIcons.video.data,
                )
              else
                VideoPlayDurationIcon(
                  duration: duration,
                  hasSound: hasSound,
                ),
            if (isTranslated ?? false)
              ImageOverlayIcon(icon: KurumiIcons.translateAlt.data),
            if (hasComments ?? false)
              ImageOverlayIcon(icon: KurumiIcons.comment.data),
            if (hasParentOrChildren ?? false)
              ImageOverlayIcon(icon: KurumiIcons.multiImage.data),
            if (isAI)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                height: 24,
                decoration: BoxDecoration(
                  color: context.extendedColorScheme.surfaceContainerOverlayDim,
                  borderRadius: const BorderRadius.all(Radius.circular(4)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'AI',
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        color: context
                            .extendedColorScheme
                            .onSurfaceContainerOverlayDim,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage(BuildContext context) {
    return Stack(
      children: [
        image,
        Positioned.fill(
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              focusColor: Kurumi.themeOf(
                context,
              ).colorScheme.primary.withAlpha(50),
              highlightColor: Colors.transparent,
              splashFactory: FasterInkSplash.splashFactory,
              splashColor: splashColor ?? Colors.black38,
              onTap: onTap,
            ),
          ),
        ),
      ],
    );
  }
}

class ImageScoreWidget extends StatelessWidget {
  const ImageScoreWidget({
    required this.score,
    super.key,
  });

  final int score;

  @override
  Widget build(BuildContext context) {
    if (score == 0) return const SizedBox.shrink();

    return Container(
      constraints: const BoxConstraints(minWidth: 28),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      decoration: const BoxDecoration(
        color: Colors.black54,
        borderRadius: BorderRadius.all(Radius.circular(8)),
      ),
      child: Text(
        NumberFormat.compact().format(score),
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: switch (score) {
            > 0 => context.colors.upvoteColor,
            < 0 => context.colors.downvoteColor,
            _ => Colors.white,
          },
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }
}

class _PageCountBadge extends StatelessWidget {
  const _PageCountBadge({required this.count});

  final int count;

  @override
  Widget build(BuildContext context) {
    final colors = Kurumi.semanticColorsOf(context);

    return Container(
      height: 24,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: colors.overlayDim,
        borderRadius: const BorderRadius.all(Radius.circular(4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 3,
        children: [
          KurumiIcon(
            KurumiIcons.pages,
            size: 14,
            color: colors.onOverlayDim,
          ),
          Text(
            '$count',
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 13,
              color: colors.onOverlayDim,
            ),
          ),
        ],
      ),
    );
  }
}
