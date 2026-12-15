// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../../foundation/platform.dart';
import '../../../../settings/providers.dart';
import '../../../../widgets/page_turn_pull.dart';
import '../../../details_pageview/widgets.dart';
import '../../../post/types.dart';
import '../types/post_details_swipe_mode.dart';

typedef PageTurnTarget = ({PageEdge edge, int from, int page});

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

          if (turning case final target?) {
            return Padding(
              padding: imageArea,
              child: _TurningMessage(feed: feed, page: target.page),
            );
          }

          final navButtonsShow =
              isDesktop && controller.overlay.value && !controller.zoom.value;

          return switch (controller.edgePull.value) {
            (edge: _, progress: _, byKey: true) when navButtonsShow =>
              const SizedBox.shrink(),
            (:final edge, :final progress, :final byKey) => _PullBadge(
              edge: edge,
              progress: progress.clamp(0.0, PageTurnPull.maxProgress),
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
            KurumiIcon(
              KurumiIcons.error,
              color: theme.colorScheme.error,
              size: 32,
            ),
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
    required this.ready,
    super.key,
    this.caption,
    this.captions = const [],
    this.size = 40,
    this.showText = true,
    this.alignment = CrossAxisAlignment.center,
    this.labelFirst = false,
  });

  final IconData icon;
  final String label;
  final String? caption;
  final List<String> captions;
  final bool ready;
  final double size;
  final bool showText;
  final CrossAxisAlignment alignment;
  final bool labelFirst;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Kurumi.themeOf(context).colorScheme;
    final extended = context.extendedColorScheme;
    final circle = AnimatedContainer(
      duration: const Duration(milliseconds: 120),
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: ready ? colorScheme.primary : extended.surfaceContainerOverlay,
        border: Border.all(
          color: ready ? colorScheme.primary : colorScheme.outline,
          width: 2,
        ),
      ),
      child: Icon(
        icon,
        size: size / 2,
        color: ready
            ? colorScheme.onPrimary
            : extended.onSurfaceContainerOverlay,
      ),
    );
    final text = IgnorePointer(
      ignoring: !showText,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 120),
        opacity: showText ? 1 : 0,
        child: PageTurnLabel(
          label: label,
          caption: caption,
          captions: captions,
          alignment: alignment,
          dense: true,
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: alignment,
      children: switch (labelFirst) {
        true => [text, const SizedBox(height: 6), circle],
        false => [circle, const SizedBox(height: 6), text],
      },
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
    final shift = 8 * progress.clamp(0.0, 1.0);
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
              opacity: progress.clamp(0.0, 1.0),
              child: PageTurnBadge(
                icon: _swipeIcon(axis, edge),
                label: label,
                ready: ready,
                alignment: switch ((axis, edge)) {
                  (Axis.horizontal, PageEdge.start) => CrossAxisAlignment.start,
                  (Axis.horizontal, PageEdge.end) => CrossAxisAlignment.end,
                  (Axis.vertical, _) => CrossAxisAlignment.center,
                },
                labelFirst: (axis, edge) == (Axis.vertical, PageEdge.end),
                // A second key press is not something the badge can show.
                caption: switch ((ready, byKey)) {
                  (true, true) => t.press_again_to_load,
                  _ => null,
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
  (Axis.horizontal, PageEdge.start) => KurumiIcons.back.data,
  (Axis.horizontal, PageEdge.end) => KurumiIcons.forward.data,
  (Axis.vertical, PageEdge.start) => KurumiIcons.arrowDown.data,
  (Axis.vertical, PageEdge.end) => KurumiIcons.arrowUp.data,
};
