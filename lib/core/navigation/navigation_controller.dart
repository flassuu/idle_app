import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';

import 'navigation_physics.dart';

class NavigationController extends ChangeNotifier {
  NavigationController({
    required TickerProvider vsync,
    required int orderLength,
    int initialIndex = 0,
    VoidCallback? onTransitionCompleted,
  })  : _orderLength = orderLength,
        _onTransitionCompleted = onTransitionCompleted,
        _currentIndex = initialIndex.clamp(0, orderLength - 1),
        _animCtrl = AnimationController(vsync: vsync) {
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

  static double _lastPageWidth = 400;

  int get currentIndex => _currentIndex;
  int get targetIndex => _targetIndex;
  double get dragOffset => _dragOffset;
  bool get isAnimating => _animCtrl.isAnimating;
  bool get isDragging => _isDragging;

  double get _pageWidth => _lastPageWidth;

  void setPageWidth(double w) {
    if (w > 0) _lastPageWidth = w;
  }

  void updateOrder(int length) {
    if (length == _orderLength) return;
    _orderLength = length;
    if (_currentIndex >= _orderLength) {
      _currentIndex = (_orderLength - 1).clamp(0, _orderLength - 1);
      _targetIndex = _currentIndex;
    }
    notifyListeners();
  }

  int get _navDir {
    final d = _targetIndex - _currentIndex;
    if (d > 0) return 1;
    if (d < 0) return -1;
    return 1;
  }

  double _scroll() {
    if (_isDragging) return _dragOffset;
    if (_animCtrl.isAnimating || _animCtrl.value > 0) {
      return -_navDir * _animCtrl.value * _pageWidth;
    }
    return 0;
  }

  double offsetForPage(int index) {
    return _scroll() + _pageWidth * (index - _currentIndex);
  }

  double scaleForPage(int index) {
    final progress = (_scroll() / _pageWidth).abs().clamp(0.0, 1.0);
    if (index == _currentIndex) return 1.0 - 0.01 * progress;
    if (index == _targetIndex) return 1.0 + 0.01 * (1 - progress);
    return 1.0;
  }

  double opacityForPage(int index) {
    final progress = (_scroll() / _pageWidth).abs().clamp(0.0, 1.0);
    if (index == _currentIndex) return 1.0 - 0.1 * progress;
    if (index == _targetIndex) return 0.9 + 0.1 * (1 - progress);
    if (_isDragging || isAnimating) return 0.0;
    return index == _currentIndex ? 1.0 : 0.0;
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

  void goToPage(int index) {
    if (index == _currentIndex || index < 0 || index >= _orderLength) return;
    _targetIndex = index;
    _isDragging = false;
    _dragOffset = 0;
    final dist = (_targetIndex - _currentIndex).abs();
    final spring = NavigationSpring.forDistance(dist);
    _simulation = SpringSimulation(spring, 0.0, 1.0, 0);
    _animCtrl.animateWith(_simulation!);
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
    final maxEdge = (_orderLength - 1 - _currentIndex) * pageW;
    final minEdge = -_currentIndex * pageW;

    if (cumulativeDx > maxEdge) {
      _dragOffset = NavigationSpring.rubberBand(cumulativeDx, maxEdge, pageW);
    } else if (cumulativeDx < minEdge) {
      _dragOffset = NavigationSpring.rubberBand(cumulativeDx, minEdge, pageW);
    } else {
      _dragOffset = cumulativeDx;
    }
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
      target = progress > 0
          ? (_currentIndex - 1).clamp(0, _orderLength - 1)
          : (_currentIndex + 1).clamp(0, _orderLength - 1);
    } else {
      target = _currentIndex;
    }

    if (target == _currentIndex) {
      final spring = NavigationSpring.snapBack;
      _simulation = SpringSimulation(spring, absProgress, 0.0, 0);
      _animCtrl.animateWith(_simulation!);
      return;
    }

    _targetIndex = target;
    final dist = (_targetIndex - _currentIndex).abs();
    final spring = NavigationSpring.forDistance(dist);
    final remaining = progress / _navDir;
    final clampVel = velocityX.abs().clamp(0.0, 3000.0);
    _simulation = SpringSimulation(spring, remaining, 1.0, clampVel);
    _animCtrl.animateWith(_simulation!);
    notifyListeners();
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

  @override
  void dispose() {
    _animCtrl.removeListener(_onAnimTick);
    _animCtrl.removeStatusListener(_onAnimStatus);
    _animCtrl.dispose();
    super.dispose();
  }
}
