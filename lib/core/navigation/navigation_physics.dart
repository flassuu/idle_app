import 'package:flutter/physics.dart';

class NavigationSpring {
  NavigationSpring._();

  static const normal = SpringDescription(
    mass: 1.0,
    stiffness: 280.0,
    damping: 22.0,
  );

  static const longDistance = SpringDescription(
    mass: 1.0,
    stiffness: 240.0,
    damping: 20.0,
  );

  static const snapBack = SpringDescription(
    mass: 1.0,
    stiffness: 400.0,
    damping: 28.0,
  );

  static SpringDescription forDistance(int distance) {
    return distance > 2 ? longDistance : normal;
  }

  static double rubberBand(double offset, double edge, double stiffness) {
    if (offset.abs() <= edge) return offset;
    final overflow = offset.abs() - edge;
    final sign = offset.sign;
    return sign * (edge + overflow * stiffness / (overflow + stiffness));
  }
}
