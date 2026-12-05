// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../../foundation/platform.dart';
import '../../../../settings/providers.dart';
import '../../../details_pageview/widgets.dart';
import '../../../post/types.dart';
import '../types/post_details_swipe_mode.dart';

typedef PageTurnTarget = ({PageEdge edge, int page});

class PageTurnIndicator extends ConsumerWidget {
  const PageTurnIndicator({
    required this.feed,
    required this.controller,
    required this.turning,
    super.key,
  });

  final PostFeed<Post> feed;
  final PostDetailsPageViewController controller;
  final PageTurnTarget? turning;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDesktop = ref.watch(appPlatformProvider).isDesktop;
    final swipeMode = ref.watch(
      imageViewerSettingsProvider.select((value) => value.swipeMode),
    );
    final axis =
        swipeMode == PostDetailsSwipeMode.vertical && !context.isLargeScreen
        ? Axis.vertical
        : Axis.horizontal;

    return Material(
      type: MaterialType.transparency,
      child: ListenableBuilder(
        listenable: Listenable.merge([
          feed,
          controller.edgePull,
          controller.sheetState,
          controller.currentPage,
          controller.overlay,
          controller.zoom,
        ]),
        builder: (context, _) {
          final imageArea = EdgeInsets.only(right: controller.sideSheetInset);

          if (turning case (:final page, edge: _)) {
            return Padding(
              padding: imageArea,
              child: _TurningMessage(feed: feed, page: page),
            );
          }

          final navButtonsShow =
              isDesktop && controller.overlay.value && !controller.zoom.value;

          return switch (controller.edgePull.value) {
            (edge: _, progress: _, byKey: true) when navButtonsShow =>
              const SizedBox.shrink(),
            (:final edge, :final progress, :final byKey) => _PullBadge(
              edge: edge,
              progress: progress.clamp(
                0.0,
                kEdgeTurnMaxFraction / kEdgeTurnFraction,
              ),
              byKey: byKey,
              axis: axis,
              inset: imageArea,
              label: _pageLabel(context, edge),
            ),
            null => const SizedBox.shrink(),
          };
        },
      ),
    );
  }

  String _pageLabel(BuildContext context, PageEdge edge) =>
      context.t.infinite_scroll.page_label(
        page: switch (edge) {
          PageEdge.start => feed.page - 1,
          PageEdge.end => feed.page + 1,
        },
      );
}

class _TurningMessage extends StatelessWidget {
  const _TurningMessage({
    required this.feed,
    required this.page,
  });

  final PostFeed<Post> feed;
  final int page;

  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final theme = Kurumi.themeOf(context);
    final textStyle = theme.textTheme.titleMedium?.copyWith(
      color: Colors.white,
    );

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: switch (feed.loadState) {
          PostFeedLoadState.failed => [
            Icon(Symbols.error, color: theme.colorScheme.error, size: 32),
            const SizedBox(height: 12),
            Text(t.infinite_scroll.page_failed(page: page), style: textStyle),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: feed.retryLoadMore,
              child: Text(t.generic.action.retry),
            ),
          ],
          _ => [
            const SizedBox.square(
              dimension: 32,
              child: CircularProgressIndicator(strokeWidth: 3),
            ),
            const SizedBox(height: 16),
            Text(t.infinite_scroll.loading_page(page: page), style: textStyle),
          ],
        },
      ),
    );
  }
}

class PageTurnBadge extends StatelessWidget {
  const PageTurnBadge({
    required this.icon,
    required this.label,
    required this.caption,
    required this.captions,
    required this.ready,
    super.key,
    this.size = 56,
    this.showText = true,
  });

  final IconData icon;
  final String label;
  final String caption;
  final List<String> captions;
  final bool ready;
  final double size;
  final bool showText;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final extended = context.extendedColorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: ready
                ? colorScheme.primary
                : extended.surfaceContainerOverlay,
            border: Border.all(
              color: ready ? colorScheme.primary : colorScheme.outline,
              width: 2,
            ),
          ),
          child: Icon(
            icon,
            color: ready
                ? colorScheme.onPrimary
                : extended.onSurfaceContainerOverlay,
          ),
        ),
        IgnorePointer(
          ignoring: !showText,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 120),
            opacity: showText ? 1 : 0,
            child: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: PageTurnLabel(
                label: label,
                caption: caption,
                captions: captions,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PullBadge extends StatelessWidget {
  const _PullBadge({
    required this.edge,
    required this.progress,
    required this.byKey,
    required this.axis,
    required this.inset,
    required this.label,
  });

  final PageEdge edge;
  final double progress;
  final bool byKey;
  final Axis axis;
  final EdgeInsets inset;
  final String label;

  @override
  Widget build(BuildContext context) {
    final t = context.t.infinite_scroll;
    final fraction = progress * kEdgeTurnFraction;
    final shift = 50 * fraction;
    final ready = progress >= 1;
    final padding = switch ((axis, edge)) {
      (Axis.horizontal, PageEdge.start) => EdgeInsets.only(left: 16 + shift),
      (Axis.horizontal, PageEdge.end) => EdgeInsets.only(right: 16 + shift),
      (Axis.vertical, PageEdge.start) => EdgeInsets.only(top: 72 + shift),
      (Axis.vertical, PageEdge.end) => EdgeInsets.only(bottom: 96 + shift),
    };

    return IgnorePointer(
      child: SafeArea(
        child: Padding(
          padding: inset + padding,
          child: Align(
            alignment: switch ((axis, edge)) {
              (Axis.horizontal, PageEdge.start) => Alignment.centerLeft,
              (Axis.horizontal, PageEdge.end) => Alignment.centerRight,
              (Axis.vertical, PageEdge.start) => Alignment.topCenter,
              (Axis.vertical, PageEdge.end) => Alignment.bottomCenter,
            },
            child: Opacity(
              opacity: (fraction * 3).clamp(0.0, 1.0),
              child: PageTurnBadge(
                icon: _swipeIcon(axis, edge),
                label: label,
                ready: ready,
                captions: [
                  t.pull_to_load,
                  t.release_to_load,
                  t.press_again_to_load,
                ],
                caption: switch ((ready, byKey)) {
                  (true, true) => t.press_again_to_load,
                  (true, false) => t.release_to_load,
                  (false, _) => t.pull_to_load,
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

IconData _swipeIcon(Axis axis, PageEdge edge) => switch ((axis, edge)) {
  (Axis.horizontal, PageEdge.start) => Symbols.arrow_back,
  (Axis.horizontal, PageEdge.end) => Symbols.arrow_forward,
  (Axis.vertical, PageEdge.start) => Symbols.arrow_downward,
  (Axis.vertical, PageEdge.end) => Symbols.arrow_upward,
};
