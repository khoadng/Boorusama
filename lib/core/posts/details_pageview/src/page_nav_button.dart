// Flutter imports:
import 'package:flutter/foundation.dart';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:i18n/i18n.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../foundation/platform.dart';
import 'page_turn_label.dart';
import 'post_details_page_view_controller.dart';

class PageNavButtons extends ConsumerWidget {
  const PageNavButtons({
    required this.controller,
    required this.axis,
    required this.swipeBlocked,
    required this.onPrevious,
    required this.onNext,
    super.key,
    this.hasPrevious,
    this.hasNext,
    this.previousTooltip,
    this.nextTooltip,
    this.startPadding = EdgeInsets.zero,
  });

  final PostDetailsPageViewController controller;
  final Axis axis;
  final bool swipeBlocked;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final ValueListenable<bool>? hasPrevious;
  final ValueListenable<bool>? hasNext;
  final String? previousTooltip;
  final String? nextTooltip;
  final EdgeInsets startPadding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDesktop = ref.watch(appPlatformProvider).isDesktop;
    if (!isDesktop && !(context.isLargeScreen && swipeBlocked)) {
      return const SizedBox.shrink();
    }

    final vertical = axis == Axis.vertical;

    return Stack(
      children: [
        PageNavButton(
          alignment: vertical ? Alignment.bottomCenter : Alignment.centerRight,
          controller: controller,
          edge: PageEdge.end,
          hasTarget: hasNext,
          tooltip: nextTooltip,
          icon: KurumiIcon(
            vertical ? KurumiIcons.chevronDown : KurumiIcons.forward,
          ),
          onPressed: onNext,
        ),
        Padding(
          padding: startPadding,
          child: PageNavButton(
            alignment: vertical ? Alignment.topCenter : Alignment.centerLeft,
            controller: controller,
            edge: PageEdge.start,
            hasTarget: hasPrevious,
            tooltip: previousTooltip,
            icon: KurumiIcon(
              vertical ? KurumiIcons.chevronUp : KurumiIcons.back,
            ),
            onPressed: onPrevious,
          ),
        ),
      ],
    );
  }
}

class PageNavButton extends StatefulWidget {
  const PageNavButton({
    required this.controller,
    required this.edge,
    required this.icon,
    required this.onPressed,
    required this.alignment,
    super.key,
    this.hasTarget,
    this.tooltip,
  });

  final PostDetailsPageViewController controller;
  final PageEdge edge;
  final Widget icon;
  final void Function()? onPressed;
  final Alignment alignment;
  final ValueListenable<bool>? hasTarget;
  final String? tooltip;

  @override
  State<PageNavButton> createState() => _PageNavButtonState();
}

class _PageNavButtonState extends State<PageNavButton> {
  var _hovered = false;
  var _focused = false;

  PostDetailsPageViewController get _controller => widget.controller;

  bool _isAtEdge(int page) => switch ((widget.hasTarget, widget.edge)) {
    (final target?, _) => !target.value,
    (null, PageEdge.start) => page <= 0,
    (null, PageEdge.end) => page >= _controller.totalPage - 1,
  };

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([
        _controller.overlay,
        _controller.zoom,
        _controller.locked,
        _controller.currentPage,
        _controller.edgePull,
        ?widget.hasTarget,
      ]),
      builder: (context, _) {
        final page = _controller.currentPage.value;
        final atEdge = _isAtEdge(page);
        final turnsPage =
            widget.hasTarget == null &&
            atEdge &&
            _controller.canTurnPast(widget.edge);
        final pull = switch (_controller.edgePull.value) {
          (:final edge, :final progress, :final byKey)
              when turnsPage && edge == widget.edge =>
            (armed: byKey && progress >= 1, dragging: !byKey),
          _ => (armed: false, dragging: false),
        };
        final hidden =
            !_controller.overlay.value ||
            _controller.zoom.value ||
            _controller.locked.value ||
            (atEdge && !turnsPage) ||
            pull.dragging;
        if (hidden) {
          // Hiding unmounts the region without an exit or blur callback.
          _hovered = false;
          _focused = false;
          return const SizedBox.shrink();
        }

        final armed = pull.armed;

        return Align(
          alignment: widget.alignment,
          child: _buildButton(
            context,
            armed: armed,
            label: switch ((turnsPage, _hovered || _focused || armed)) {
              (true, true) => _controller.edgeTurnLabel?.call(widget.edge),
              _ => null,
            },
            onPressed: turnsPage
                ? () => _controller.turnPastEdge(widget.edge)
                : widget.onPressed,
          ),
        );
      },
    );
  }

  Widget _buildButton(
    BuildContext context, {
    required bool armed,
    required String? label,
    required VoidCallback? onPressed,
  }) {
    final theme = Kurumi.themeOf(context);
    final colorScheme = theme.colorScheme;
    final extended = context.extendedColorScheme;
    final t = context.t.infinite_scroll;

    final button = Focus(
      canRequestFocus: false,
      skipTraversal: true,
      onFocusChange: (focused) => setState(() => _focused = focused),
      child: MouseRegion(
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: KurumiTooltip(
          message: switch ((widget.tooltip, widget.edge)) {
            (final tooltip?, _) => tooltip,
            (null, PageEdge.start) => t.previous_page,
            (null, PageEdge.end) => t.next_page,
          },
          child: MaterialButton(
            color: armed
                ? colorScheme.primary
                : extended.surfaceContainerOverlay,
            shape: const CircleBorder(),
            padding: context.isLargeScreen ? const EdgeInsets.all(8) : null,
            onPressed: onPressed,
            child: Theme(
              data: theme.copyWith(
                iconTheme: theme.iconTheme.copyWith(
                  color: armed
                      ? colorScheme.onPrimary
                      : extended.onSurfaceContainerOverlay,
                ),
              ),
              child: widget.icon,
            ),
          ),
        ),
      ),
    );

    final labelAbove = widget.alignment == Alignment.bottomCenter;
    final (crossAxis, left, right) = switch (widget.alignment) {
      Alignment.centerRight => (
        CrossAxisAlignment.end,
        -160.0,
        8.0,
      ),
      Alignment.centerLeft => (
        CrossAxisAlignment.start,
        8.0,
        -160.0,
      ),
      _ => (CrossAxisAlignment.center, -80.0, -80.0),
    };
    Widget text(String label) => IgnorePointer(
      child: Align(
        alignment: switch (crossAxis) {
          CrossAxisAlignment.end => Alignment.centerRight,
          CrossAxisAlignment.start => Alignment.centerLeft,
          _ => Alignment.center,
        },
        child: PageTurnLabel(
          label: label,
          caption: armed ? t.press_again_to_load : t.click_to_load,
          captions: [t.click_to_load, t.press_again_to_load],
          alignment: crossAxis,
        ),
      ),
    );

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.center,
      children: [
        button,
        if (label != null)
          Positioned(
            top: labelAbove ? 0 : null,
            bottom: labelAbove ? null : 0,
            left: left,
            right: right,
            child: FractionalTranslation(
              translation: Offset(0, labelAbove ? -1 : 1),
              child: Padding(
                padding: EdgeInsets.only(
                  top: labelAbove ? 0 : 8,
                  bottom: labelAbove ? 8 : 0,
                ),
                child: text(label),
              ),
            ),
          ),
      ],
    );
  }
}
