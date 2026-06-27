import 'package:flutter/material.dart';

class SmoothAppearAnimation extends StatefulWidget {
  final Widget child;
  final int delayMs;
  final double slideX;
  final double slideY;
  final double scale;

  const SmoothAppearAnimation({
    super.key,
    required this.child,
    this.delayMs = 0,
    this.slideX = 0.0,
    this.slideY = 16.0,
    this.scale = 1.0,
  });

  @override
  State<SmoothAppearAnimation> createState() => _SmoothAppearAnimationState();
}

class _SmoothAppearAnimationState extends State<SmoothAppearAnimation>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 125),
      lowerBound: 0.0,
      upperBound: 1.0,
    );
    if (widget.delayMs > 0) {
      Future.delayed(Duration(milliseconds: widget.delayMs), _ctrl.forward);
    } else {
      _ctrl.forward();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (context, child) {
        final v = _ctrl.value;
        final slideX = widget.slideX * (1 - v);
        final slideY = widget.slideY * (1 - v);
        final scale = widget.scale + (1.0 - widget.scale) * v;
        final opacity = v;

        return Transform.translate(
          offset: Offset(slideX, slideY),
          child: Transform.scale(
            scale: scale,
            child: Opacity(opacity: opacity, child: child),
          ),
        );
      },
      child: widget.child,
    );
  }
}