// Dart imports:
import 'dart:async';

// Flutter imports:
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

// Package imports:
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:kurumi/kurumi.dart';
import 'package:kurumi/material.dart';
import 'package:material_symbols_icons/symbols.dart';

// Project imports:
import '../../../../foundation/mobile.dart';
import '../../../../foundation/platform.dart';
import '../../../settings/providers.dart';
import '../../../widgets/page_turn_pull.dart';
import '../../slideshow/widgets.dart';
import 'constants.dart';
import 'drag_sheet.dart';
import 'lock_dim.dart';
import 'page_nav_button.dart';
import 'pointer_count_on_screen.dart';
import 'post_details_overlay.dart';
import 'post_details_page_view_controller.dart';
import 'post_details_shortcuts.dart';
import 'sheet_state_storage.dart';
import 'side_sheet.dart';

// Dart imports:
// ignore_for_file: prefer_int_literals

enum ViewMode {
  horizontal,
  vertical,
}

class PostDetailsPageView extends ConsumerStatefulWidget {
  const PostDetailsPageView({
    required this.sheetBuilder,
    required this.itemCount,
    required this.itemBuilder,
    required this.checkIfLargeScreen,
    super.key,
    this.maxSize = 0.7,
    this.controller,
    this.onSwipeDownThresholdReached,
    this.onExpanded,
    this.onShrink,
    this.onPageChanged,
    this.swipeDownThreshold = 20,
    this.actions = const [],
    this.leftActions = const [],
    this.bottomSheet,
    this.sheetStateStorage,
    this.disableAnimation = false,
    this.viewMode = ViewMode.horizontal,
    this.mainContentBuilder,
  });

  final Widget Function(BuildContext, ScrollController? scrollController)
  sheetBuilder;
  final int itemCount;
  final IndexedWidgetBuilder itemBuilder;
  final double maxSize;
  final double swipeDownThreshold;

  final List<Widget> actions;
  final List<Widget> leftActions;
  final Widget? bottomSheet;

  final void Function()? onSwipeDownThresholdReached;
  final void Function()? onExpanded;
  final void Function()? onShrink;
  final void Function(int page)? onPageChanged;

  final PostDetailsPageViewController? controller;
  final SheetStateStorage? sheetStateStorage;

  final bool disableAnimation;
  final bool Function() checkIfLargeScreen;
  final ViewMode viewMode;

  // Terrible hack to allow wrapping main content with MouseRegion from outside
  final Widget Function(BuildContext context, Widget child)? mainContentBuilder;

  @override
  ConsumerState<PostDetailsPageView> createState() =>
      _PostDetailsPageViewState();
}

class _PostDetailsPageViewState extends ConsumerState<PostDetailsPageView>
    with TickerProviderStateMixin {
  final _pointerCount = ValueNotifier(0);
  final _interacting = ValueNotifier(false);
  var _freestyleMoveStartOffset = Offset.zero;
  var _freestyleMoveScale = 1.0;

  late final PostDetailsPageViewController _controller;

  late final _overlayAnimController = !widget.disableAnimation
      ? AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 150),
        )
      : null;

  late final _overlayCurvedAnimation = _overlayAnimController != null
      ? CurvedAnimation(
          parent: _overlayAnimController,
          curve: Curves.easeOutCirc,
        )
      : null;

  late final _bottomInfoAnimController = !widget.disableAnimation
      ? AnimationController(
          vsync: this,
          duration: const Duration(milliseconds: 150),
        )
      : null;

  late final _bottomInfoCurvedAnimation = _bottomInfoAnimController != null
      ? CurvedAnimation(
          parent: _bottomInfoAnimController,
          curve: Curves.easeOutCirc,
        )
      : null;

  final _isSheetAnimating = ValueNotifier(false);

  late AnimationController _sheetAnimController;
  late Animation<double> _displacementAnim;
  late Animation<Offset> _sideSheetSlideAnim;

  bool get isLargeScreen => widget.checkIfLargeScreen();
  bool get isVerticalMode => widget.viewMode == ViewMode.vertical;
  bool get useVerticalLayout => isVerticalMode && !isLargeScreen;

  @override
  void initState() {
    super.initState();

    // Single animation controller to sync displacement and side sheet slide
    _sheetAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );

    // Animate the displacement box width
    _displacementAnim =
        Tween<double>(
          begin: 0.0,
          end: kSideSheetWidth,
        ).animate(
          CurvedAnimation(
            parent: _sheetAnimController,
            curve: Curves.easeInOut,
          ),
        );

    // Animate the side sheet's position from offscreen to onscreen
    _sideSheetSlideAnim =
        Tween<Offset>(
          begin: const Offset(1.0, 0.0),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: _sheetAnimController,
            curve: Curves.easeInOut,
          ),
        );

    _controller =
        widget.controller ??
        PostDetailsPageViewController(
          initialPage: 0,
          checkIfLargeScreen: widget.checkIfLargeScreen,
          totalPage: () => widget.itemCount,
          viewMode: widget.viewMode,
        );

    _controller.pageController.addListener(_onPageChanged);
    _controller.sheetController.addListener(_onSheetChanged);
    _controller.verticalPosition.addListener(_onVerticalPositionChanged);
    _controller.sheetState.addListener(_onSheetStateChanged);
    _controller
      ..attachOverlayAnimController(_overlayAnimController)
      ..attachBottomSheetAnimController(_bottomInfoAnimController);

    _isSheetAnimating.addListener(_onSheetAnimatingChanged);

    final currentExpanded = _controller.sheetState.value.isExpanded;

    // auto expand side sheet if it was expanded before
    if (isLargeScreen && !currentExpanded && !isVerticalMode) {
      final expanded = widget.sheetStateStorage?.loadExpandedState();

      if (expanded ?? false) {
        _controller.sheetState.value = SheetState.expanded;
        // Set the controller value immediately to skip the opening animation
        _sheetAnimController.value = 1;
      }
    }

    if (_controller.initialHideOverlay) {
      Future.delayed(
        const Duration(milliseconds: 250),
        () {
          if (!mounted) return;
          hideSystemStatus();
        },
      );
    }
  }

  void _onPop() {
    if (Kurumi.enableHeroTransition && !widget.disableAnimation) {
      _controller.forceHideOverlay.value = true;
      _controller.forceHideBottomSheet.value = true;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.restoreSystemStatus();
    });
  }

  void _onSheetAnimatingChanged() {
    // Only control overlay when in expanded state
    if (!_controller.sheetState.value.isExpanded) return;
  }

  void _onPageChanged() {
    final page = _controller.pageController.page;

    _controller.precisePage.value = page;

    final pageNum = page?.round();

    if (pageNum == null) return;

    if (pageNum != _controller.page) {
      _controller.currentPage.value = pageNum;

      _controller.sheetState.value = switch (_controller.sheetState.value) {
        SheetState.expanded => SheetState.expanded,
        SheetState.collapsed => SheetState.collapsed,
        SheetState.hidden => SheetState.collapsed,
      };

      _controller.cancelEdgePull();
      widget.onPageChanged?.call(pageNum);

      // Hide UI elements when page changes
      if (_controller.initialHideOverlay && !isLargeScreen) {
        _controller.hideAllUI();
      }
    }
  }

  void _onVerticalPositionChanged() {
    if (_controller.animating.value || _controller.isExpanded) return;

    final dy = _controller.verticalPosition.value;

    if (dy > 0) return;

    final size = _controller.sheetController.pixelsToSize(dy.abs());

    _controller.sheetController.jumpTo(size);
  }

  void _onSheetChanged() {
    final size = _controller.sheetController.size;

    if (size > widget.maxSize) {
      return;
    }

    final dis = _clampToZero(_controller.sheetController.sizeToPixels(size));

    _controller.setDisplacement(dis);

    // Handle case when sheet is closed by dragging down, this is not handled by the controller
    if (dis <= 0 && _controller.isExpanded) {
      _controller.sheetState.value = SheetState.hidden;
    }

    if (dis <= 200 && _controller.isExpanded) {
      if (!_controller.previouslyForcedShowUIByDrag) {
        // Delay to next frame to wait for the sheet state to change before showing the overlay
        WidgetsBinding.instance.addPostFrameCallback((_) {
          _controller.showBottomSheet();
        });
      } else {
        // UI was previously forced to show by drag, so we don't want to show it again here
      }
    }
  }

  void _onSheetStateChanged() {
    if (_controller.isExpanded) {
      widget.onExpanded?.call();
    } else {
      if (_controller.sheetState.value == SheetState.hidden) {
        widget.onShrink?.call();
      }

      // Hide UI elements when sheet is collapsed if it was previously forced to show by drag
      if (_controller.previouslyForcedShowUIByDrag) {
        _controller
          ..hideOverlay()
          ..previouslyForcedShowUIByDrag = false;
      }
    }

    if (isLargeScreen && !isVerticalMode) {
      widget.sheetStateStorage?.persistExpandedState(_controller.isExpanded);
    }

    // sync the side sheet slide animation with the sheet state
    _sheetAnimController.value = _controller.isExpanded ? 1 : 0;
  }

  @override
  void dispose() {
    _controller.sheetState.removeListener(_onSheetStateChanged);
    _controller.pageController.removeListener(_onPageChanged);
    _controller.sheetController.removeListener(_onSheetChanged);

    _controller
      ..detachOverlayAnimController()
      ..detachBottomSheetAnimController();

    _isSheetAnimating.removeListener(_onSheetAnimatingChanged);

    _pointerCount.dispose();
    _interacting.dispose();
    _edgeShift.dispose();
    _edgeSettle.dispose();
    _isSheetAnimating.dispose();

    _overlayCurvedAnimation?.dispose();
    _overlayAnimController?.dispose();
    _sheetAnimController.dispose();
    _bottomInfoAnimController?.dispose();
    _bottomInfoCurvedAnimation?.dispose();

    if (widget.controller == null) {
      _controller.dispose();
    }

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PostDetailsShortcuts(
      controller: _controller,
      useVerticalLayout: useVerticalLayout,
      isLargeScreen: isLargeScreen,
      child: Stack(
        children: [
          Row(
            children: [
              Expanded(
                child: SlideshowOverlay(
                  controller: _controller.slideshowController,
                  onStop: _controller.stopSlideshow,
                  child: switch (widget.mainContentBuilder) {
                    null => _buildMain(),
                    final builder => builder(
                      context,
                      _buildMain(),
                    ),
                  },
                ),
              ),
              if (!isLargeScreen)
                const SizedBox.shrink()
              else if (!widget.disableAnimation)
                AnimatedBuilder(
                  animation: _displacementAnim,
                  builder: (context, child) {
                    return SizedBox(width: _displacementAnim.value);
                  },
                )
              else
                _buildSideSheet(),
              ValueListenableBuilder(
                valueListenable: _controller.sheetState,
                builder: (_, state, _) => PopScope(
                  canPop: switch (isLargeScreen) {
                    true => true,
                    false => !state.isExpanded,
                  },
                  onPopInvokedWithResult: (didPop, _) {
                    switch ((didPop, isLargeScreen)) {
                      case (true, _):
                        _onPop();
                      // A large screen never blocks the pop itself, so a
                      // blocked pop belongs to something else, like a menu.
                      case (false, false) when _controller.isExpanded:
                        _controller.resetSheet();
                      case _:
                    }
                  },
                  child: const SizedBox.shrink(),
                ),
              ),
            ],
          ),
          if (isLargeScreen && !widget.disableAnimation)
            Align(
              alignment: Alignment.centerRight,
              child: SlideTransition(
                position: _sideSheetSlideAnim,
                child: _buildSideSheet(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSideSheet() {
    return ValueListenableBuilder(
      valueListenable: _controller.forceHideOverlay,
      builder: (_, hide, child) => hide ? const SizedBox.shrink() : child!,
      child: LockDim(
        controller: _controller,
        child: SideSheet(
          controller: _controller,
          sheetBuilder: widget.sheetBuilder,
          animationController: _sheetAnimController,
        ),
      ),
    );
  }

  Widget _buildMain() {
    final bottomSheet = widget.bottomSheet;

    return Stack(
      children: [
        Positioned.fill(
          child: Column(
            children: [
              Expanded(
                child: ValueListenableBuilder(
                  valueListenable: _interacting,
                  builder: (_, interacting, _) => ValueListenableBuilder(
                    valueListenable: _controller.swipe,
                    builder: (_, swipe, _) => ValueListenableBuilder(
                      valueListenable: _controller.locked,
                      builder: (_, locked, _) => _buildPageView(
                        swipe && !locked,
                        interacting,
                      ),
                    ),
                  ),
                ),
              ),
              _buildBottomDisplacement(),
            ],
          ),
        ),
        Positioned.fill(
          child: ValueListenableBuilder(
            valueListenable: _controller.locked,
            builder: (_, locked, _) => locked
                ? const AbsorbPointer(
                    child: ColoredBox(color: Color(0x99000000)),
                  )
                : const SizedBox.shrink(),
          ),
        ),
        if (bottomSheet != null && !isLargeScreen)
          Align(
            alignment: Alignment.bottomCenter,
            child: ValueListenableBuilder(
              valueListenable: _controller.forceHideBottomSheet,
              builder: (_, hide, _) => hide
                  ? const SizedBox.shrink()
                  : LockDim(
                      controller: _controller,
                      child: _fadeOnEdgePull(
                        _bottomInfoAnimController != null
                            ? SlideTransition(
                                position: Tween(
                                  begin: const Offset(0, 1),
                                  end: Offset.zero,
                                ).animate(_bottomInfoAnimController),
                                child: ColoredBox(
                                  color: Kurumi.themeOf(context)
                                      .colorScheme
                                      .surface,
                                  child: FadeTransition(
                                    opacity:
                                        Tween(
                                          begin: 0.0,
                                          end: 1.0,
                                        ).animate(
                                          CurvedAnimation(
                                            parent: _bottomInfoAnimController,
                                            curve: Curves.easeInCubic,
                                          ),
                                        ),
                                    child: bottomSheet,
                                  ),
                                ),
                              )
                            : bottomSheet,
                      ),
                    ),
            ),
          ),
        Align(
          alignment: Alignment.bottomCenter,
          child: !isLargeScreen
              ? LockDim(
                  controller: _controller,
                  child: DragSheet(
                    sheetBuilder: widget.sheetBuilder,
                    pageViewController: _controller,
                    isSheetAnimating: _isSheetAnimating,
                  ),
                )
              : const SizedBox.shrink(),
        ),
        PostDetailsOverlay(
          controller: _controller,
          leftActions: widget.leftActions,
          actions: widget.actions,
          useVerticalLayout: useVerticalLayout,
          isLargeScreen: isLargeScreen,
          sheetAnimController: _sheetAnimController,
          overlayCurvedAnimation: _overlayCurvedAnimation,
          disableAnimation: widget.disableAnimation,
        ),
      ],
    );
  }

  Widget _fadeOnEdgePull(Widget child) {
    if (!useVerticalLayout) return child;

    return ValueListenableBuilder(
      valueListenable: _controller.edgePull,
      builder: (_, pull, child) => Opacity(
        opacity: switch (pull) {
          (edge: PageEdge.end, :final progress, byKey: false) =>
            1 - progress.clamp(0.0, 1.0),
          _ => 1,
        },
        child: child,
      ),
      child: child,
    );
  }

  Widget _buildBottomDisplacement() {
    return !isLargeScreen
        ? ValueListenableBuilder(
            valueListenable: _controller.sheetMaxSize,
            builder: (_, maxSize, _) => ValueListenableBuilder(
              valueListenable: _controller.sheetState,
              builder: (_, state, _) => ValueListenableBuilder(
                valueListenable: _controller.displacement,
                builder: (context, dis, child) {
                  final maxSheetSize =
                      maxSize * MediaQuery.sizeOf(context).longestSide;

                  return state.isExpanded &&
                          dis >
                              maxSheetSize -
                                  0.01 // 0.01 is for rounding error e.g: 419.99999999999
                      ? SizedBox(
                          height: maxSheetSize,
                        )
                      : ValueListenableBuilder(
                          valueListenable: _pointerCount,
                          builder: (_, count, _) => SizedBox(
                            height: dis,
                          ),
                        );
                },
              ),
            ),
          )
        : const SizedBox.shrink();
  }

  Widget _buildPageView(
    bool swipe,
    bool interacting,
  ) {
    final isPortrait = !context.isLargeScreen;

    return ValueListenableBuilder(
      valueListenable: _controller.sheetState,
      builder: (_, state, _) {
        final blockSwipe = !swipe || state.isExpanded || interacting;

        return NotificationListener<OverscrollIndicatorNotification>(
          onNotification: _onOverscrollIndicator,
          child: NotificationListener<ScrollNotification>(
            onNotification: _onPageScroll,
            child: ValueListenableBuilder(
              valueListenable: _edgeShift,
              builder: (_, shift, child) => Transform.translate(
                offset: switch (useVerticalLayout) {
                  true => Offset(0, -shift),
                  false => Offset(-shift, 0),
                },
                child: child,
              ),
              child: PageView.builder(
                scrollDirection: useVerticalLayout
                    ? Axis.vertical
                    : Axis.horizontal,
                onPageChanged: blockSwipe && !isPortrait
                    ? (_) => _controller.startCooldownTimer()
                    : null,
                controller: _controller.pageController,
                physics: blockSwipe
                    ? const NeverScrollableScrollPhysics()
                    : _pagePhysics,
                itemCount: widget.itemCount,
                itemBuilder: (context, index) => _buildItem(index, blockSwipe),
              ),
            ),
          ),
        );
      },
    );
  }

  final _edgeShift = ValueNotifier(0.0);
  late final _pagePhysics = _PostDetailsPagePhysics(
    interceptUserOffset: _interceptEdgeDrag,
    canPullPastEdge: () =>
        _controller.canTurnPast(PageEdge.start) ||
        _controller.canTurnPast(PageEdge.end),
  );
  var _edgeDragStartedAtEdge = false;
  var _edgeDragging = false;
  var _edgeDragDistance = 0.0;
  var _edgePull = PageTurnPull.of(0);

  bool _onOverscrollIndicator(OverscrollIndicatorNotification notification) {
    final edge = notification.leading ? PageEdge.start : PageEdge.end;
    if (_controller.canTurnPast(edge)) notification.disallowIndicator();
    return false;
  }

  bool _onPageScroll(ScrollNotification notification) {
    if (notification.depth != 0) return false;

    switch (notification) {
      case ScrollStartNotification(dragDetails: _?, :final metrics):
        _edgeSettle.stop();
        if (_controller.edgePull.value case (
          byKey: true,
          edge: _,
          progress: _,
        )) {
          _controller.cancelEdgePull();
        }
        _edgePull = PageTurnPull.of(
          switch ((context.size, useVerticalLayout)) {
            (final size?, true) => size.height,
            (final size?, false) => size.width,
            (null, _) => metrics.viewportDimension,
          },
        );
        _edgeDragStartedAtEdge = _isAtStart(metrics) || _isAtEnd(metrics);
        _edgeDragging = true;
      // Both arrive when a drag ends, so release only once.
      case UserScrollNotification(direction: ScrollDirection.idle) ||
              ScrollEndNotification()
          when _edgeDragging:
        _edgeDragging = false;
        _edgeDragStartedAtEdge = false;
        _releaseEdgeDrag();
    }
    return false;
  }

  bool _isAtStart(ScrollMetrics metrics) =>
      metrics.pixels <= metrics.minScrollExtent + 0.5;

  bool _isAtEnd(ScrollMetrics metrics) =>
      metrics.pixels >= metrics.maxScrollExtent - 0.5;

  // Finger travel past an edge feeds the page turn instead of the pager, and
  // dragging back shrinks it first, so the page only moves once it is gone.
  double _interceptEdgeDrag(ScrollMetrics metrics, double delta) {
    if (!_edgeDragStartedAtEdge) return delta;

    final pulling = switch (_edgeDragDistance) {
      > 0 => true,
      < 0 => true,
      _ when delta < 0 && _isAtEnd(metrics) => _controller.canTurnPast(
        PageEdge.end,
      ),
      _ when delta > 0 && _isAtStart(metrics) => _controller.canTurnPast(
        PageEdge.start,
      ),
      _ => false,
    };
    if (!pulling) return delta;

    final current = _edgeDragDistance;
    final next = current - delta;
    if (next != 0 && next.sign != current.sign && current != 0) {
      _setEdgeDragDistance(0);
      return -next;
    }
    _setEdgeDragDistance(next);
    return 0;
  }

  late final _edgeSettle = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 200),
  );

  void _releaseEdgeDrag() {
    final reach = _edgePull.reach;
    final distance = _edgeDragDistance.clamp(-reach, reach);
    final shift = _edgeShift.value;
    final turning = (_controller.edgePull.value?.progress ?? 0) >= 1;
    _controller.releaseEdgePull();
    if (distance == 0) return;

    final settle = CurvedAnimation(
      parent: _edgeSettle,
      curve: Curves.easeOutCubic,
    );
    void onTick() {
      if (turning) {
        _edgeDragDistance = 0;
        _edgeShift.value = shift * (1 - settle.value);
      } else {
        _setEdgeDragDistance(distance * (1 - settle.value));
      }
    }

    _edgeSettle
      ..stop()
      ..value = 0;
    settle.addListener(onTick);
    _edgeSettle.forward().whenCompleteOrCancel(() {
      settle
        ..removeListener(onTick)
        ..dispose();
      // A new drag stops the settle and carries on from where it got to.
      if (mounted && _edgeSettle.isCompleted) _setEdgeDragDistance(0);
    });
  }

  void _setEdgeDragDistance(double distance) {
    _edgeDragDistance = distance;
    if (distance == 0) {
      _edgeShift.value = 0;
      _controller.cancelEdgePull();
      return;
    }

    final pull = _edgePull;
    if (pull.trigger == 0) return;

    final edge = distance > 0 ? PageEdge.end : PageEdge.start;
    final progress = pull.progressOf(distance);
    final previous = _controller.edgePull.value?.progress ?? 0;
    _edgeShift.value = progress * pull.trigger * distance.sign;
    _controller.pullPastEdge(edge, progress);

    if (previous < 1 &&
        progress >= 1 &&
        ref.read(hapticFeedbackLevelProvider).isBalanceAndAbove) {
      HapticFeedback.selectionClick();
    }
  }

  final _dummyAlwaysFalse = ValueNotifier(false);

  Widget _buildItem(int index, bool blockSwipe) {
    List<Widget> buildNavButtons() {
      final isVertical = useVerticalLayout;

      return [
        PageNavButton(
          alignment: isVertical
              ? Alignment.bottomCenter
              : Alignment.centerRight,
          controller: _controller,
          edge: PageEdge.end,
          icon: Icon(
            isVertical ? Symbols.keyboard_arrow_down : Symbols.arrow_forward,
          ),
          onPressed: () => _controller.nextPage(duration: Duration.zero),
        ),
        PageNavButton(
          alignment: isVertical ? Alignment.topCenter : Alignment.centerLeft,
          controller: _controller,
          edge: PageEdge.start,
          icon: Icon(
            isVertical ? Symbols.keyboard_arrow_up : Symbols.arrow_back,
          ),
          onPressed: () => _controller.previousPage(duration: Duration.zero),
        ),
      ];
    }

    final isSmall = !isLargeScreen;

    return Stack(
      children: [
        Positioned.fill(
          child: ValueListenableBuilder(
            valueListenable: !isSmall || useVerticalLayout
                ? _dummyAlwaysFalse
                : _controller.canPull,
            builder: (_, canPull, _) => PointerCountOnScreen(
              enable: isSmall,
              onCountChanged: (count) {
                _pointerCount.value = count;
                _interacting.value = count > 1;
              },
              child: ValueListenableBuilder(
                valueListenable: !isSmall || useVerticalLayout
                    ? _dummyAlwaysFalse
                    : _controller.pulling,
                builder: (_, pulling, _) => GestureDetector(
                  onVerticalDragStart:
                      canPull && !_interacting.value && !useVerticalLayout
                      ? _onVerticalDragStart
                      : null,
                  onVerticalDragUpdate: pulling && !useVerticalLayout
                      ? _onVerticalDragUpdate
                      : null,
                  onVerticalDragEnd: pulling && !useVerticalLayout
                      ? _onVerticalDragEnd
                      : null,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([
                      _controller.freestyleMoveOffset,
                      _controller.sheetState,
                    ]),
                    builder: (context, childAb) => Transform(
                      alignment: Alignment.center,
                      transform: Matrix4.identity()
                        ..translateByDouble(
                          _controller.freestyleMoveOffset.value.dx,
                          _controller.freestyleMoveOffset.value.dy,
                          0,
                          1,
                        )
                        ..scaledByDouble(
                          _freestyleMoveScale,
                          _freestyleMoveScale,
                          _freestyleMoveScale,
                          1,
                        ),
                      child: childAb,
                    ),
                    child: widget.itemBuilder(context, index),
                  ),
                ),
              ),
            ),
          ),
        ),
        if (ref.read(appPlatformProvider).isDesktop)
          ...buildNavButtons()
        else if (!isSmall)
          if (blockSwipe) ...buildNavButtons(),
      ],
    );
  }

  void _onVerticalDragStart(DragStartDetails details) {
    _controller.pulling.value = true;

    if (!_controller.isExpanded) {
      _freestyleMoveStartOffset = details.globalPosition;
      _freestyleMoveScale = 1.0;
    }
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    _controller.dragUpdate(details);

    if (_controller.freestyleMoving.value) {
      if (_controller.verticalPosition.value <= 0) return;

      // Calculate scale first
      final movePercent =
          details.globalPosition.dy - _freestyleMoveStartOffset.dy;
      final normalizedPercent = movePercent / widget.swipeDownThreshold;
      _freestyleMoveScale =
          1.0 -
          (normalizedPercent * _kSwipeDownScaleFactor).clamp(
            0.0,
            _kSwipeDownScaleFactor,
          );

      // Adjust translation based on scale
      final scaledOffset = details.globalPosition - _freestyleMoveStartOffset;
      // Apply scale compensation to keep the image centered
      final scaleCompensation =
          (1 - _freestyleMoveScale) *
          (_freestyleMoveStartOffset.dy - details.globalPosition.dy) /
          2;

      _controller.freestyleMoveOffset.value = Offset(
        scaledOffset.dx,
        scaledOffset.dy + scaleCompensation,
      );
    }
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    _controller.pulling.value = false;

    // Check if drag distance exceeds threshold for dismissal
    if (_controller.freestyleMoveOffset.value.dy.abs() >
        widget.swipeDownThreshold) {
      if (widget.onSwipeDownThresholdReached != null) {
        widget.onSwipeDownThresholdReached?.call();
      } else {
        Navigator.of(context).maybePop();
        return;
      }
      // scale back to 1.0
      _freestyleMoveScale = 1.0;
    } else {
      // Animate back to original position
      _animateBackToPosition();
      _freestyleMoveScale = 1.0;
    }

    _controller.freestyleMoveOffset.value = Offset.zero;

    _controller.dragEnd();
  }

  void _animateBackToPosition() {
    final startOffset = _controller.freestyleMoveOffset.value;

    final animController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );

    final animation =
        Tween(
          begin: startOffset,
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: animController,
            curve: Curves.easeOut,
          ),
        );

    animation.addListener(() {
      if (mounted) {
        _controller.freestyleMoveOffset.value = animation.value;
      }
    });

    // Start animation
    animController.forward().then((_) {
      animController.dispose();
    });
  }
}

// Disables deferred image loading during page transitions.
// Flutter's ScrollAwareImageProvider defers image loading when scroll velocity
// is high, which can cause images (especially GIFs) to silently never load
// if the widget is disposed before the deferred retry fires.
// See https://github.com/flutter/flutter/pull/48536
class _PostDetailsPagePhysics extends ScrollPhysics {
  const _PostDetailsPagePhysics({
    this.interceptUserOffset,
    this.canPullPastEdge,
    super.parent,
  });

  final double Function(ScrollMetrics metrics, double delta)?
  interceptUserOffset;
  final bool Function()? canPullPastEdge;

  @override
  _PostDetailsPagePhysics applyTo(ScrollPhysics? ancestor) {
    return _PostDetailsPagePhysics(
      interceptUserOffset: interceptUserOffset,
      canPullPastEdge: canPullPastEdge,
      parent: buildParent(ancestor),
    );
  }

  // A single post has nothing to scroll, so the pager would refuse the drag
  // that pulls to the next or previous page.
  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) =>
      super.shouldAcceptUserOffset(position) ||
      (canPullPastEdge?.call() ?? false);

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    final remaining = interceptUserOffset?.call(position, offset) ?? offset;
    return super.applyPhysicsToUserOffset(position, remaining);
  }

  @override
  SpringDescription get spring => const SpringDescription(
    mass: 1,
    stiffness: 400,
    damping: 40,
  );

  @override
  bool recommendDeferredLoading(
    double velocity,
    ScrollMetrics metrics,
    BuildContext context,
  ) => false;
}

const _kSwipeDownScaleFactor = 0.2;

double _clampToZero(
  double value, {
  double threshold = 0.01,
}) {
  if (value.isNaN) return 0.0;
  return value.abs() < threshold ? 0.0 : value;
}
