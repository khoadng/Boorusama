// Package imports:
import 'package:kurumi/material.dart';

// Project imports:
import 'post_details_page_view_controller.dart';

class LockDim extends StatelessWidget {
  const LockDim({
    required this.controller,
    required this.child,
    super.key,
  });

  final PostDetailsPageViewController controller;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: controller.locked,
      builder: (_, locked, child) => ExcludeFocus(
        excluding: locked,
        child: IgnorePointer(
          ignoring: locked,
          child: Opacity(opacity: locked ? 0.35 : 1, child: child),
        ),
      ),
      child: child,
    );
  }
}
