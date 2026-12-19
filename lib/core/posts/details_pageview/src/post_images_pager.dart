// Flutter imports:
import 'package:flutter/gestures.dart';

// Package imports:
import 'package:kurumi/material.dart';

// Project imports:
import 'immediate_load_scroll_physics.dart';
import 'page_nav_button.dart';
import 'post_details_page_view_controller.dart';

class PostImagesPager extends StatefulWidget {
  const PostImagesPager({
    required this.controller,
    required this.axis,
    required this.pageCount,
    required this.selection,
    required this.selectedPage,
    required this.onPageChanged,
    required this.itemBuilder,
    super.key,
    this.previousTooltip,
    this.nextTooltip,
  });

  final PostDetailsPageViewController controller;
  final Axis axis;
  final int pageCount;
  final Listenable selection;
  final int Function() selectedPage;
  final ValueChanged<int> onPageChanged;
  final IndexedWidgetBuilder itemBuilder;
  final String? previousTooltip;
  final String? nextTooltip;

  @override
  State<PostImagesPager> createState() => _PostImagesPagerState();
}

class _PostImagesPagerState extends State<PostImagesPager> {
  late final _pageController = PageController(
    initialPage: widget.selectedPage(),
  );
  late final _hasPrevious = ValueNotifier(widget.selectedPage() > 0);
  late final _hasNext = ValueNotifier(
    widget.selectedPage() < widget.pageCount - 1,
  );
  Drag? _drag;

  PostDetailsPageViewController get _controller => widget.controller;

  Axis get _axis => widget.axis;

  @override
  void initState() {
    super.initState();
    widget.selection.addListener(_onSelectionChanged);
  }

  @override
  void didUpdateWidget(PostImagesPager oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.selection != widget.selection) {
      oldWidget.selection.removeListener(_onSelectionChanged);
      widget.selection.addListener(_onSelectionChanged);
    }
  }

  @override
  void dispose() {
    widget.selection.removeListener(_onSelectionChanged);
    _drag?.cancel();
    _pageController.dispose();
    _hasPrevious.dispose();
    _hasNext.dispose();
    super.dispose();
  }

  void _onSelectionChanged() {
    if (!_pageController.hasClients) return;

    final target = widget.selectedPage();
    if (_pageController.page?.round() != target) {
      _pageController.jumpToPage(target);
    }
  }

  void _onPageChanged(int page) {
    _hasPrevious.value = page > 0;
    _hasNext.value = page < widget.pageCount - 1;
    widget.onPageChanged(page);
  }

  bool _canDrag(double travel) {
    if (!_pageController.hasClients || travel == 0) return false;

    final position = _pageController.position;
    final towardsNext =
        (travel < 0) != axisDirectionIsReversed(position.axisDirection);

    return switch (towardsNext) {
      true => position.pixels < position.maxScrollExtent - 0.5,
      false => position.pixels > position.minScrollExtent + 0.5,
    };
  }

  void _onDragStart(DragStartDetails details) {
    if (!_pageController.hasClients) return;

    _drag = _pageController.position.drag(details, () => _drag = null);
  }

  void _step(int delta) {
    if (!_pageController.hasClients) return;

    final page = _pageController.page?.round() ?? widget.selectedPage();
    _pageController.jumpToPage(
      (page + delta).clamp(0, widget.pageCount - 1),
    );
  }

  Map<Type, GestureRecognizerFactory> _gestures(BuildContext context) {
    final devices = ScrollConfiguration.of(context).dragDevices;

    return switch (_axis) {
      Axis.vertical => {
        _VerticalPagesDragRecognizer:
            GestureRecognizerFactoryWithHandlers<_VerticalPagesDragRecognizer>(
              () => _VerticalPagesDragRecognizer(supportedDevices: devices),
              (recognizer) => _configure(recognizer, devices),
            ),
      },
      Axis.horizontal => {
        _HorizontalPagesDragRecognizer:
            GestureRecognizerFactoryWithHandlers<
              _HorizontalPagesDragRecognizer
            >(
              () => _HorizontalPagesDragRecognizer(supportedDevices: devices),
              (recognizer) => _configure(recognizer, devices),
            ),
      },
    };
  }

  void _configure<R extends DragGestureRecognizer>(
    R recognizer,
    Set<PointerDeviceKind> devices,
  ) {
    if (recognizer case final _PagesDragRecognizer gated) {
      gated.canDrag = _canDrag;
    }
    recognizer
      // Match the parent viewer’s drag threshold so slow drags reach the pager first.
      ..gestureSettings = MediaQuery.gestureSettingsOf(context)
      ..supportedDevices = devices
      ..onStart = _onDragStart
      ..onUpdate = _onDragUpdate
      ..onEnd = _onDragEnd
      ..onCancel = _onDragCancel;
  }

  void _onDragUpdate(DragUpdateDetails details) {
    _drag?.update(details);
  }

  void _onDragEnd(DragEndDetails details) {
    _drag?.end(details);
  }

  void _onDragCancel() {
    _drag?.cancel();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _controller.swipeBlockers,
      builder: (context, _) {
        final blocked = _controller.swipeBlocked;

        return Stack(
          children: [
            Positioned.fill(
              child: RawGestureDetector(
                gestures: switch (blocked) {
                  true => const {},
                  false => _gestures(context),
                },
                child: PageView.builder(
                  controller: _pageController,
                  scrollDirection: _axis,
                  physics: const _PagesPhysics(),
                  itemCount: widget.pageCount,
                  onPageChanged: _onPageChanged,
                  itemBuilder: widget.itemBuilder,
                ),
              ),
            ),
            Positioned.fill(
              child: PageNavButtons(
                controller: _controller,
                axis: _axis,
                swipeBlocked: blocked,
                hasPrevious: _hasPrevious,
                hasNext: _hasNext,
                previousTooltip: widget.previousTooltip,
                nextTooltip: widget.nextTooltip,
                startPadding: EdgeInsets.only(
                  top: switch (_axis) {
                    Axis.vertical =>
                      MediaQuery.paddingOf(context).top + kToolbarHeight,
                    Axis.horizontal => 0,
                  },
                ),
                onPrevious: () => _step(-1),
                onNext: () => _step(1),
              ),
            ),
          ],
        );
      },
    );
  }
}

mixin _PagesDragRecognizer on OneSequenceGestureRecognizer {
  bool Function(double travel)? canDrag;
  var _travel = 0.0;

  double _along(Offset delta);

  bool get _allowed => canDrag?.call(_travel) ?? false;

  @override
  void addAllowedPointer(PointerDownEvent event) {
    super.addAllowedPointer(event);
    _travel = 0;
  }

  @override
  void handleEvent(PointerEvent event) {
    if (event is PointerMoveEvent) _travel += _along(event.delta);
    super.handleEvent(event);
  }
}

class _VerticalPagesDragRecognizer extends VerticalDragGestureRecognizer
    with _PagesDragRecognizer {
  _VerticalPagesDragRecognizer({super.supportedDevices});

  @override
  double _along(Offset delta) => delta.dy;

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) =>
      super.hasSufficientGlobalDistanceToAccept(
        pointerDeviceKind,
        deviceTouchSlop,
      ) &&
      _allowed;
}

class _HorizontalPagesDragRecognizer extends HorizontalDragGestureRecognizer
    with _PagesDragRecognizer {
  _HorizontalPagesDragRecognizer({super.supportedDevices});

  @override
  double _along(Offset delta) => delta.dx;

  @override
  bool hasSufficientGlobalDistanceToAccept(
    PointerDeviceKind pointerDeviceKind,
    double? deviceTouchSlop,
  ) =>
      super.hasSufficientGlobalDistanceToAccept(
        pointerDeviceKind,
        deviceTouchSlop,
      ) &&
      _allowed;
}

class _PagesPhysics extends ImmediateLoadScrollPhysics {
  const _PagesPhysics({super.parent});

  @override
  _PagesPhysics applyTo(ScrollPhysics? ancestor) =>
      _PagesPhysics(parent: buildParent(ancestor));

  @override
  bool shouldAcceptUserOffset(ScrollMetrics position) => false;
}
