// Package imports:
import 'package:kurumi/material.dart';

// Disables deferred image loading during page transitions.
// Flutter's ScrollAwareImageProvider defers image loading when scroll velocity
// is high, which can cause images (especially GIFs) to silently never load
// if the widget is disposed before the deferred retry fires.
// See https://github.com/flutter/flutter/pull/48536
abstract class ImmediateLoadScrollPhysics extends ScrollPhysics {
  const ImmediateLoadScrollPhysics({super.parent});

  @override
  bool recommendDeferredLoading(
    double velocity,
    ScrollMetrics metrics,
    BuildContext context,
  ) => false;
}
