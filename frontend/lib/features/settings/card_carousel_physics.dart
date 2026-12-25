import 'package:flutter/material.dart';

/// Settle on a complete card after a drag, with room to flick past several.
class CardCarouselPhysics extends ScrollPhysics {
  const CardCarouselPhysics(this.stride, {super.parent});

  final double stride;

  @override
  CardCarouselPhysics applyTo(ScrollPhysics? ancestor) =>
      CardCarouselPhysics(stride, parent: buildParent(ancestor));

  @override
  Simulation? createBallisticSimulation(
    ScrollMetrics position,
    double velocity,
  ) {
    if (position.outOfRange || (position.atEdge && velocity == 0)) {
      return super.createBallisticSimulation(position, velocity);
    }
    final tolerance = toleranceFor(position);
    final projected = position.pixels + velocity * .13;
    final target = (projected / stride).round() * stride;
    final max = position.maxScrollExtent;
    final snap = (projected - max).abs() < (projected - target).abs()
        ? max
        : target.clamp(0.0, max);
    if ((snap - position.pixels).abs() < tolerance.distance) return null;
    return ScrollSpringSimulation(
      spring,
      position.pixels,
      snap,
      velocity,
      tolerance: tolerance,
    );
  }
}
