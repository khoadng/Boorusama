// Flutter imports:
import 'package:flutter/services.dart';

// Package imports:
import 'package:kurumi/material.dart';

// Project imports:
import '../../../../widgets/page_turn_pull.dart';

class SwipeTo extends StatefulWidget {
  const SwipeTo({
    required this.child,
    required this.rightSwipeWidget,
    required this.leftSwipeWidget,
    super.key,
    this.onRightSwipe,
    this.onLeftSwipe,
    this.animationDuration = const Duration(milliseconds: 150),
    this.enabled = true,
    this.swipeLeftEnabled = true,
    this.swipeRightEnabled = true,
    this.hapticFeedbackEnabled = false,
  });
  final Widget child;
  final Duration animationDuration;
  final Widget? rightSwipeWidget;
  final Widget? leftSwipeWidget;
  final GestureDragEndCallback? onRightSwipe;
  final GestureDragEndCallback? onLeftSwipe;

  final bool enabled;
  final bool swipeLeftEnabled;
  final bool swipeRightEnabled;
  final bool hapticFeedbackEnabled;

  @override
  State<SwipeTo> createState() => _SwipeToState();
}

class _SwipeToState extends State<SwipeTo> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  Offset _dragStartOffset = Offset.zero;
  // Signed pixels the grid has been pulled, positive to the right.
  double _distance = 0;
  double _width = 0;
  var _pull = PageTurnPull.of(0);
  var _wasStationary = false;
  var _hasTriggeredThresholdHaptic = false;

  late var enabled = widget.enabled;
  // Left = -1, Right = 1
  int? _swipeDirection;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.animationDuration,
    );
  }

  @override
  void didUpdateWidget(covariant SwipeTo oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.enabled != widget.enabled) {
      setState(() {
        enabled = widget.enabled;
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _handleDragStart(DragStartDetails details) {
    _dragStartOffset = details.globalPosition;
    _width = context.size?.width ?? 0;
    _pull = PageTurnPull.of(_width);
    _wasStationary = false;
    _hasTriggeredThresholdHaptic = false;
  }

  void _handleDragUpdate(DragUpdateDetails details) {
    // Determine the swipe direction
    _swipeDirection ??= details.delta.dx > 0 ? 1 : -1;

    if (_swipeDirection == 1 && !widget.swipeRightEnabled) {
      return;
    } else if (_swipeDirection == -1 && !widget.swipeLeftEnabled) {
      return;
    }

    final reach = _pull.reach;
    final dx = switch (_swipeDirection) {
      1 => (details.globalPosition.dx - _dragStartOffset.dx).clamp(0.0, reach),
      _ => (details.globalPosition.dx - _dragStartOffset.dx).clamp(-reach, 0.0),
    };
    final ready = _pull.progressOf(dx) >= 1;

    if (details.delta.dx.abs() < 1.5 && ready) {
      _wasStationary = true;
    }

    if (widget.hapticFeedbackEnabled &&
        !_hasTriggeredThresholdHaptic &&
        ready) {
      HapticFeedback.selectionClick();
      _hasTriggeredThresholdHaptic = true;
    }

    setState(() {
      _distance = dx;
    });
  }

  void _handleDragEnd(DragEndDetails details) {
    final dx = _distance;
    if (dx != 0 && _pull.turnsOn(dx)) {
      final swipeRight = dx > 0;

      // Trigger exit confirmation haptic only if user was stationary at threshold
      if (widget.hapticFeedbackEnabled && _wasStationary) {
        HapticFeedback.mediumImpact();
      }

      if (swipeRight && widget.onRightSwipe != null) {
        widget.onRightSwipe!(details);
      } else if (!swipeRight && widget.onLeftSwipe != null) {
        widget.onLeftSwipe!(details);
      }
      _controller.forward().then((_) => _controller.reverse());
    } else {
      _controller.reverse();
    }
    setState(() {
      _distance = 0;
      _swipeDirection = null;
      _wasStationary = false;
      _hasTriggeredThresholdHaptic = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final progress = _pull.progressOf(_distance).clamp(0.0, 1.0);
    final slide = switch (_width) {
      > 0 => Offset(_distance / _width, 0),
      _ => Offset.zero,
    };
    final chipShift = 8 * progress;

    return GestureDetector(
      onHorizontalDragStart: enabled ? _handleDragStart : null,
      onHorizontalDragUpdate: enabled ? _handleDragUpdate : null,
      onHorizontalDragEnd: enabled ? _handleDragEnd : null,
      behavior: HitTestBehavior.translucent,
      child: Stack(
        alignment: Alignment.center,
        fit: StackFit.passthrough,
        children: [
          SlideTransition(
            position: AlwaysStoppedAnimation(slide),
            child: widget.child,
          ),
          Positioned(
            left: _distance >= 0 ? chipShift : null,
            right: _distance < 0 ? chipShift : null,
            child: IgnorePointer(
              child: Padding(
                padding: const EdgeInsets.only(left: 16, right: 16),
                child: Opacity(
                  opacity: progress,
                  child: _distance > 0
                      ? widget.rightSwipeWidget
                      : widget.leftSwipeWidget,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
