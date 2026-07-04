import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'navigation_physics.dart';

enum NavigationDirection { left, right, none }

class NavigationController extends ChangeNotifier {
  NavigationController({
    required TickerProvider vsync,
    required int orderLength,
    int initialIndex = 0,
    VoidCallback? onTransitionCompleted,
  })  : _orderLength = orderLength,
        _onTransitionCompleted = onTransitionCompleted,
        _currentIndex = initialIndex.clamp(0, orderLength - 1),
        _animCtrl = AnimationController(vsync: vsync, value: 0.0) {
    _animCtrl.addListener(_onAnimTick);
    _animCtrl.addStatusListener(_onAnimStatus);
  }

  final AnimationController _animCtrl;
  final VoidCallback? _onTransitionCompleted;
  Simulation? _simulation;
  int _orderLength;
  int _currentIndex;
  int _targetIndex = 0;
  double _dragOffset = 0;
  bool _isDragging = false;

  int get currentIndex => _currentIndex;
  int get targetIndex => _targetIndex;
  double get dragOffset => _dragOffset;
  bool get isAnimating => _animCtrl.isAnimating;
  bool get isDragging => _isDragging;

  double get _pageWidth =>
      WidgetsBinding.instance.platformDispatcher.views.first.physicalSize
              .shortestSide /
      WidgetsBinding.instance.platformDispatcher.views.first.devicePixelRatio;

  void updateOrder(int length) {
    if (length == _orderLength) return;
    _orderLength = length;
    if (_currentIndex >= _orderLength) {
      _currentIndex = (_orderLength - 1).clamp(0, _orderLength - 1);
      _targetIndex = _currentIndex;
    }
    notifyListeners();
  }

  NavigationDirection directionTo(int index) {
    if (index == _currentIndex) return NavigationDirection.none;
    return index > _currentIndex
        ? NavigationDirection.right
        : NavigationDirection.left;
  }

  int distanceTo(int index) {
    return (index - _currentIndex).abs();
  }

  void goToPage(int index) {
    if (index == _currentIndex || index < 0 || index >= _orderLength) return;
    _targetIndex = index;
    _isDragging = false;
    _dragOffset = 0;
    final dist = distanceTo(index);
    final spring = NavigationSpring.forDistance(dist);
    final velocity = _animCtrl.isAnimating ? _animCtrl.velocity : 0.0;
    _simulation = SpringSimulation(spring, 0.0, 1.0, velocity.abs());
    _animCtrl.animateWith(_simulation!);
    notifyListeners();
  }

  void jumpToPage(int index) {
    if (index < 0 || index >= _orderLength) return;
    _animCtrl.reset();
    _currentIndex = index;
    _targetIndex = index;
    _dragOffset = 0;
    _isDragging = false;
    notifyListeners();
  }

  void startDrag() {
    _animCtrl.stop();
    _isDragging = true;
    _dragOffset = 0;
    _targetIndex = _currentIndex;
    notifyListeners();
  }

  void updateDrag(double cumulativeDx) {
    if (!_isDragging) return;
    final pageW = _pageWidth;
    final maxOffset = (_orderLength - 1 - _currentIndex) * pageW;
    final minOffset = -_currentIndex * pageW;

    if (cumulativeDx > maxOffset) {
      _dragOffset =
          NavigationSpring.rubberBand(cumulativeDx, maxOffset, pageW);
    } else if (cumulativeDx < minOffset) {
      _dragOffset =
          NavigationSpring.rubberBand(cumulativeDx, minOffset, pageW);
    } else {
      _dragOffset = cumulativeDx;
    }

    final delta = -_dragOffset / pageW;
    final newTarget = (_currentIndex + delta.round()).clamp(0, _orderLength - 1);
    _targetIndex = newTarget;
    notifyListeners();
  }

  void endDrag(double velocityX) {
    if (!_isDragging) return;
    _isDragging = false;

    final pageW = _pageWidth;
    final progress = _dragOffset / pageW;
    final absProgress = progress.abs();

    int target;
    if (absProgress > 0.35) {
      if (progress > 0) {
        target = (_currentIndex - 1).clamp(0, _orderLength - 1);
      } else {
        target = (_currentIndex + 1).clamp(0, _orderLength - 1);
      }
    } else {
      target = _currentIndex;
    }

    if (target == _currentIndex) {
      _snapBack(velocityX);
      return;
    }

    _targetIndex = target;
    final dist = (_targetIndex - _currentIndex).abs();
    final spring = NavigationSpring.forDistance(dist);
    final dir = _navDir;
    _simulation = SpringSimulation(
      spring,
      _dragOffset / dir,
      1.0,
      velocityX.abs(),
    );
    _animCtrl.animateWith(_simulation!);
    notifyListeners();
  }

  void _snapBack(double velocity) {
    final spring = NavigationSpring.snapBack;
    _simulation =
        SpringSimulation(spring, _dragOffset.abs(), 0.0, velocity.abs());
    _animCtrl.animateWith(_simulation!);
  }

  void completeTransition() {
    _animCtrl.reset();
    _dragOffset = 0;
    _currentIndex = _targetIndex;
    _onTransitionCompleted?.call();
    notifyListeners();
  }

  void _onAnimTick() {
    notifyListeners();
  }

  void _onAnimStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed) {
      completeTransition();
    }
    if (status == AnimationStatus.dismissed) {
      _animCtrl.reset();
      _dragOffset = 0;
      notifyListeners();
    }
  }

  int get _navDir {
    final d = _targetIndex - _currentIndex;
    if (d > 0) return 1;
    if (d < 0) return -1;
    return 1;
  }

  /// Returns the horizontal offset for a page at [index].
  /// Uses the drag offset directly: dragging right (positive) means current
  /// page moves right, revealing the previous page on the left.
  /// progress=0 → 0 offset, progress=1 → full pageWidth offset.
  double offsetForPage(int index) {
    final pageW = _pageWidth;

    if (_isDragging) {
      final scroll = _dragOffset;
      if (index == _currentIndex) return scroll;
      final dir = _navDir;
      if (dir > 0 && index > _currentIndex && index <= _targetIndex) {
        return scroll + pageW * (_currentIndex - index);
      }
      if (dir < 0 && index < _currentIndex && index >= _targetIndex) {
        return scroll + pageW * (_currentIndex - index);
      }
      return 0.0;
    }

    if (_animCtrl.isAnimating || _animCtrl.value > 0) {
      final t = _animCtrl.value;
      final dir = _navDir;
      if (index == _currentIndex) return -dir * t * pageW;
      if (index == _targetIndex) return dir * (1 - t) * pageW;
    }

    if (index == _currentIndex) return 0.0;
    return _dragOffset;
  }

  double scaleForPage(int index) {
    if (index == _currentIndex && !isAnimating && !_isDragging) return 1.0;

    final progress =
        (_dragOffset / _pageWidth).abs().clamp(0.0, 1.0);
    if (_isDragging) {
      if (index == _currentIndex) return 1.0 - 0.01 * progress;
      if (index == _targetIndex) return 1.0 + 0.01 * (1 - progress);
      return 1.0;
    }

    if (isAnimating || _animCtrl.value > 0) {
      final t = _animCtrl.value;
      if (index == _currentIndex) return 1.0 - 0.01 * t;
      if (index == _targetIndex) return 1.0 + 0.01 * (1 - t);
      return 1.0;
    }

    return 1.0;
  }

  double opacityForPage(int index) {
    if (index == _currentIndex && !isAnimating && !_isDragging) return 1.0;

    final progress =
        (_dragOffset / _pageWidth).abs().clamp(0.0, 1.0);
    if (_isDragging) {
      if (index == _currentIndex) return 1.0 - 0.1 * progress;
      if (index == _targetIndex) return 0.9 + 0.1 * (1 - progress);
      return 0.0;
    }

    if (isAnimating || _animCtrl.value > 0) {
      final t = _animCtrl.value;
      if (index == _currentIndex) return 1.0 - 0.1 * t;
      if (index == _targetIndex) return 0.9 + 0.1 * (1 - t);
      return 0.0;
    }

    return 0.0;
  }

  bool isPageVisible(int index) {
    if (index == _currentIndex) return true;
    return index == _targetIndex || isAnimating || _isDragging;
  }

  @override
  void dispose() {
    _animCtrl.removeListener(_onAnimTick);
    _animCtrl.removeStatusListener(_onAnimStatus);
    _animCtrl.dispose();
    super.dispose();
  }
}
