// Dart imports:
import 'dart:math' as math;

// Package imports:
import 'package:equatable/equatable.dart';

// How far a pull past the edge of a pager or a paginated grid has to travel to
// turn the page. It follows the screen on phones but stops growing on wide
// windows.
class PageTurnPull extends Equatable {
  const PageTurnPull._(this.trigger);

  factory PageTurnPull.of(double extent) => PageTurnPull._(
    math.max(0, math.min(extent * _triggerFraction, _maxTrigger)),
  );

  static const maxProgress = 7 / 6;

  static const _triggerFraction = 0.3;
  static const _maxTrigger = 120.0;

  final double trigger;

  double get reach => trigger * maxProgress;

  double progressOf(double distance) => switch (trigger) {
    <= 0 => 0,
    _ => (distance.abs() / trigger).clamp(0.0, maxProgress),
  };

  bool turnsOn(double distance) => progressOf(distance) >= 1;

  @override
  List<Object?> get props => [trigger];
}
