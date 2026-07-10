import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../back_navigation/app_back_service.dart';
import '../localization/app_localizations.dart';
import '../settings/app_settings.dart';
import '../settings/settings_providers.dart';
import '../../shared/widgets/smooth_appear_animation.dart';

import '../../features/todo/ui/todo_list_screen.dart';
import '../../features/todo/ui/todo_detail_screen.dart';
import '../../features/todo/ui/category_manager_screen.dart';
import '../../features/habits/ui/habit_list_screen.dart';
import '../../features/habits/ui/habit_detail_screen.dart';
import '../../features/home/ui/home_screen.dart';
import '../../features/settings/ui/settings_screen.dart';
import '../../features/settings/ui/general_settings_screen.dart';
import '../../features/settings/ui/nav_bar_settings_screen.dart';
import '../../features/settings/ui/appearance_screen.dart';
import '../../features/settings/ui/backup_restore_screen.dart';
import '../../features/stats/ui/stats_screen.dart';
import '../../features/pomodoro/ui/projects_screen.dart';
import '../../features/pomodoro/ui/pomodoro_screen.dart';
import '../../features/bad_habits/ui/addictions_screen.dart';

GoRoute _route(String path, Widget Function(GoRouterState) builder, {List<GoRoute>? subRoutes}) {
  return GoRoute(
    path: path,
    routes: subRoutes ?? [],
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: ValueKey(state.matchedLocation),
        child: builder(state),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(1, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: animation,
              curve: Curves.easeInOutCubic,
            )),
            child: child,
          );
        },
      );
    },
  );
}

final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

class _TracingObserver extends NavigatorObserver {
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    debugPrint('===== OBSERVER: didPop route=${route.settings.name ?? route.settings.runtimeType} =====');
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    debugPrint('===== OBSERVER: didPush route=${route.settings.name ?? route.settings.runtimeType} =====');
  }
}

final appRouterProvider = GoRouter(
  navigatorKey: _rootNavigatorKey,
  observers: <NavigatorObserver>[_TracingObserver()],
  initialLocation: '/home',
  routes: [
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (_, _, child) => _MainShell(child: child),
      routes: [
        _route('/home', (_) => const HomeScreen()),
        _route('/tasks', (_) => const TodoListScreen()),
        _route('/habits', (_) => const HabitListScreen()),
        _route('/projects', (_) => const ProjectsScreen()),
        _route('/pomodoro', (_) => const PomodoroScreen()),
        _route('/addictions', (_) => const AddictionsScreen()),
        _route('/stats', (_) => const StatsScreen()),
        _route('/settings', (_) => const SettingsScreen(), subRoutes: [
          _route('general', (_) => const GeneralSettingsScreen()),
          _route('navbar', (_) => const NavBarSettingsScreen()),
          _route('appearance', (_) => const AppearanceScreen()),
          _route('backup', (_) => const BackupRestoreScreen()),
        ]),
        _route('/tasks/:id', (state) => TodoDetailScreen(id: state.pathParameters['id']!)),
        _route('/habits/:id', (state) => HabitDetailScreen(id: state.pathParameters['id']!)),
        _route('/tasks/categories', (_) => const CategoryManagerScreen()),
      ],
    ),
  ],
);

abstract final class ShellController {
  static void Function(int index)? _goToTab;
  static bool anyTileDragging = false;

  static void goToTab(int index) => _goToTab?.call(index);
}

class _MainShell extends ConsumerStatefulWidget {
  final Widget child;
  const _MainShell({required this.child});

  @override
  ConsumerState<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<_MainShell>
    with TickerProviderStateMixin {
  static const _fabStaggerMs = 50;
  static const _fabItemAnimMs = 200;
  static const _fabTotalMs = 300;
  static const _swipeThreshold = 30.0;
  static const _transitionMs = 300;

  late final AnimationController _fabAnimController;
  late List<CurvedAnimation> _fabItemAnimations;
  late final AnimationController _transitionCtrl;
  String _lastDirection = 'left';
  bool _isFabMenuOpen = false;
  bool _isDragSelecting = false;
  int _hoveredFabIndex = -1;
  final List<GlobalKey> _fabItemKeys = [];
  int? _swipePointer;
  double _swipeStartX = 0;
  ui.Image? _capturedImage;
  bool _navigating = false;
  final _repaintKey = GlobalKey();
  AppBackService? _backService;

  String _routeForItem(NavItemId item) {
    switch (item) {
      case NavItemId.tasks: return '/tasks';
      case NavItemId.habits: return '/habits';
      case NavItemId.home: return '/home';
      case NavItemId.projects: return '/projects';
      case NavItemId.pomodoro: return '/pomodoro';
      case NavItemId.addictions: return '/addictions';
      case NavItemId.stats: return '/stats';
      case NavItemId.settings: return '/settings';
    }
  }

  String _transitionDirection(NavItemId target) {
    final currentPath = GoRouterState.of(context).uri.toString();
    final order = [...ref.read(navToolbarProvider), ...ref.read(navFabProvider)];
    final fromIdx = order.indexWhere((e) => _routeForItem(e) == currentPath);
    final toIdx = order.indexOf(target);
    if (fromIdx < 0 || toIdx < 0) return 'left';
    return toIdx > fromIdx ? 'left' : 'right';
  }

  Future<void> _captureAndGo(String route, String dir) async {
    if (_navigating) return;
    _navigating = true;
    _lastDirection = dir;
    final boundary = _repaintKey.currentContext?.findRenderObject();
    if (boundary is RenderRepaintBoundary) {
      try {
        final image = await boundary.toImage(pixelRatio: 1.0);
        if (!mounted) {
          _navigating = false;
          return;
        }
        context.go(route);
        setState(() {
          _capturedImage?.dispose();
          _capturedImage = image;
        });
        _transitionCtrl.forward(from: 0);
      } catch (_) {
        if (mounted) {
          context.go(route);
        }
      }
    } else {
      context.go(route);
    }
    _navigating = false;
  }

  void _navigateTo(NavItemId item) {
    final route = _routeForItem(item);
    final currentPath = GoRouterState.of(context).uri.toString();
    if (route == currentPath) return;
    _captureAndGo(route, _transitionDirection(item));
  }

  void _onToolbarTap(NavItemId item) {
    final route = _routeForItem(item);
    final currentPath = GoRouterState.of(context).uri.toString();
    if (route == currentPath) return;
    HapticFeedback.selectionClick();
    _captureAndGo(route, _transitionDirection(item));
  }

  void _swipeNavigate(int offset) {
    final order = [...ref.read(navToolbarProvider), ...ref.read(navFabProvider)];
    final currentPath = GoRouterState.of(context).uri.toString();
    final fromIdx = order.indexWhere((e) => _routeForItem(e) == currentPath);
    if (fromIdx < 0) return;
    final toIdx = (fromIdx + offset).clamp(0, order.length - 1);
    if (toIdx == fromIdx) return;
    final dir = toIdx > fromIdx ? 'left' : 'right';
    _captureAndGo(_routeForItem(order[toIdx]), dir);
  }

  void _onSwipeDown(PointerDownEvent e) {
    _swipePointer = e.pointer;
    _swipeStartX = e.position.dx;
  }

  void _onSwipeUp(PointerUpEvent e) {
    if (e.pointer != _swipePointer) return;
    final dx = e.position.dx - _swipeStartX;
    if (dx.abs() > _swipeThreshold) {
      _swipeNavigate(dx > 0 ? -1 : 1);
    }
    _swipePointer = null;
  }

  void _onSwipeCancel(PointerCancelEvent e) {
    if (e.pointer != _swipePointer) return;
    _swipePointer = null;
  }

  void _initFabAnim(int count) {
    for (final a in _fabItemAnimations) { a.dispose(); }
    _fabItemAnimations = List.generate(count, (i) {
      final ri = count - 1 - i;
      final start = (ri * _fabStaggerMs) / _fabTotalMs;
      final end = ((ri * _fabStaggerMs) + _fabItemAnimMs) / _fabTotalMs;
      return CurvedAnimation(
        parent: _fabAnimController,
        curve: Interval(
          start.clamp(0.0, 1.0),
          end.clamp(0.0, 1.0),
          curve: Curves.easeOutBack,
        ),
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _backService ??= AppBackService(
      router: GoRouter.of(context),
      shellNavigatorKey: _shellNavigatorKey,
    );
  }

  @override
  void initState() {
    super.initState();
    _transitionCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: _transitionMs),
    );
    _transitionCtrl.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        setState(() {
          _transitionCtrl.reset();
          _capturedImage = null;
        });
      }
    });
    ShellController._goToTab = (int index) {
      const items = [NavItemId.tasks, NavItemId.habits, NavItemId.home];
      if (index >= 0 && index < items.length) {
        _navigateTo(items[index]);
      }
    };
    _fabAnimController = AnimationController(
      duration: const Duration(milliseconds: _fabTotalMs),
      vsync: this,
    );
    _fabItemAnimations = [];
  }

  void _syncFabAnimations(int count) {
    if (_fabItemAnimations.length == count) return;
    _isFabMenuOpen = false;
    _fabAnimController.stop();
    _fabAnimController.reset();
    _initFabAnim(count);
  }

  void _initFabItemKeys(int count) {
    while (_fabItemKeys.length < count) {
      _fabItemKeys.add(GlobalKey());
    }
    while (_fabItemKeys.length > count) {
      _fabItemKeys.removeLast();
    }
  }

  void _toggleFabMenu() {
    if (_isDragSelecting) return;
    HapticFeedback.lightImpact();
    final fabCount = ref.read(navFabProvider).length;
    _syncFabAnimations(fabCount);
    setState(() => _isFabMenuOpen = !_isFabMenuOpen);
    if (_isFabMenuOpen) {
      _fabAnimController.forward();
    } else {
      _fabAnimController.reverse();
    }
  }

  void _closeFabMenuThen(VoidCallback? action) {
    HapticFeedback.selectionClick();
    _fabAnimController.stop();
    _fabAnimController.reset();
    setState(() {
      _isFabMenuOpen = false;
      _isDragSelecting = false;
    });
    action?.call();
  }

  void _closeFabMenuSmooth() {
    _fabAnimController.stop();
    _fabAnimController.reverse();
    setState(() {
      _isFabMenuOpen = false;
      _isDragSelecting = false;
      _hoveredFabIndex = -1;
    });
  }

  // ── Instant touch + drag selection ──

  bool _fabWasOpenBeforeTouch = false;

  void _onFabFingerDown() {
    _fabWasOpenBeforeTouch = _isFabMenuOpen;
    if (!_isFabMenuOpen) {
      final fabCount = ref.read(navFabProvider).length;
      _syncFabAnimations(fabCount);
      _initFabItemKeys(fabCount);
      setState(() => _isFabMenuOpen = true);
      _fabAnimController.forward();
    }
  }

  void _onFabTap() {
    if (_isDragSelecting) return;
    if (_fabWasOpenBeforeTouch) {
      _closeFabMenuSmooth();
    }
  }

  void _onFabEnterDragMode(LongPressStartDetails details) {
    HapticFeedback.lightImpact();
    setState(() {
      _isDragSelecting = true;
      _hoveredFabIndex = -1;
    });
  }

  NavItemId? _getActiveFabItem() {
    final currentPath = GoRouterState.of(context).uri.toString();
    for (final item in ref.read(navFabProvider)) {
      final route = _routeForItem(item);
      if (currentPath == route || currentPath.startsWith('$route/')) return item;
    }
    return null;
  }

  void _onFabLongPressMoveUpdate(LongPressMoveUpdateDetails details) {
    if (!_isDragSelecting) return;
    final newIndex = _findFabItemAtPosition(details.globalPosition);
    if (newIndex != _hoveredFabIndex && newIndex >= 0) {
      HapticFeedback.selectionClick();
    }
    if (newIndex != _hoveredFabIndex) {
      setState(() => _hoveredFabIndex = newIndex);
    }
  }

  void _onFabLongPressEnd(LongPressEndDetails details) {
    if (!_isDragSelecting) return;
    if (_hoveredFabIndex >= 0) {
      final items = ref.read(navFabProvider);
      if (_hoveredFabIndex < items.length) {
        HapticFeedback.selectionClick();
        _closeFabMenuThen(() => _navigateTo(items[_hoveredFabIndex]));
      }
    } else {
      _closeFabMenuSmooth();
    }
  }

  void _onFabLongPressCancel() {
    if (!_isDragSelecting) return;
    _closeFabMenuSmooth();
  }

  int _findFabItemAtPosition(Offset globalPos) {
    for (int i = 0; i < _fabItemKeys.length; i++) {
      final ctx = _fabItemKeys[i].currentContext;
      if (ctx == null) continue;
      final box = ctx.findRenderObject() as RenderBox?;
      if (box == null) continue;
      final localPos = box.globalToLocal(globalPos);
      if (box.paintBounds.contains(localPos)) return i;
    }
    return -1;
  }

  @override
  void dispose() {
    ShellController._goToTab = null;
    _transitionCtrl.dispose();
    for (final a in _fabItemAnimations) { a.dispose(); }
    _fabAnimController.dispose();
    _capturedImage?.dispose();
    super.dispose();
  }

  Widget _buildToolbar(ColorScheme cs, List<NavItemId> items) {
    final currentPath = GoRouterState.of(context).uri.toString();
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: items.map((item) {
          return _AnimatedNavItem(
            icon: item.icon,
            label: item.label,
            isSelected: _routeForItem(item) == currentPath,
            onTap: () => _onToolbarTap(item),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildSpeedDial(ColorScheme cs, List<NavItemId> items) {
    _initFabItemKeys(items.length);
    return IgnorePointer(
      ignoring: _fabAnimController.value < 1 && !_isFabMenuOpen,
      child: SizedBox(
        width: 170,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: List.generate(items.length, (i) {
            return Padding(
              padding: EdgeInsets.only(bottom: i < items.length - 1 ? 8 : 0),
              child: _SpeedDialItem(
                key: _fabItemKeys[i],
                animation: _fabItemAnimations[i],
                icon: items[i].icon,
                label: items[i].label,
                isHovered: _isDragSelecting && _hoveredFabIndex == i,
                onTap: () => _closeFabMenuThen(() => _navigateTo(items[i])),
              ),
            );
          }),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final toolbarItems = ref.watch(navToolbarProvider);
    final fabItems = ref.watch(navFabProvider);

    _syncFabAnimations(fabItems.length);
    final showFabMenu = _fabAnimController.value > 0 || _isFabMenuOpen;
    final isLeft = _lastDirection == 'left';

    Widget body;
    if (_capturedImage != null) {
      body = Stack(
        children: [
          SlideTransition(
            position: Tween<Offset>(
              begin: Offset.zero,
              end: isLeft ? const Offset(-1.0, 0) : const Offset(1.0, 0),
            ).animate(CurvedAnimation(
              parent: _transitionCtrl,
              curve: Curves.easeInOutCubic,
            )),
            child: RawImage(
              image: _capturedImage!,
              fit: BoxFit.cover,
            ),
          ),
          SlideTransition(
            position: Tween<Offset>(
              begin: isLeft ? const Offset(1.0, 0) : const Offset(-1.0, 0),
              end: Offset.zero,
            ).animate(CurvedAnimation(
              parent: _transitionCtrl,
              curve: Curves.easeInOutCubic,
            )),
            child: widget.child,
          ),
        ],
      );
    } else {
      body = RepaintBoundary(
        key: _repaintKey,
        child: widget.child,
      );
    }

    debugPrint('══════ _MainShell.build: PopScope rendered ══════');
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        debugPrint('══════ POP SCOPE CALLED didPop=$didPop ══════');
        if (didPop) return;
        _backService?.handleBack(context, AppLocalizations.of(context).swipeAgainToExit);
      },
      child: Scaffold(
      body: Stack(
        children: [
          body,
          if (!_isDragSelecting && _isFabMenuOpen)
            Positioned.fill(
              child: GestureDetector(
                onTap: _toggleFabMenu,
                child: Container(color: Colors.transparent),
              ),
            ),
          if (showFabMenu)
            Positioned(
              right: 12,
              bottom: 20,
              child: _buildSpeedDial(colorScheme, fabItems),
            ),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
        child: Row(
          children: [
            Expanded(
              child: Listener(
                onPointerDown: _onSwipeDown,
                onPointerUp: _onSwipeUp,
                onPointerCancel: _onSwipeCancel,
                child: _buildToolbar(colorScheme, toolbarItems),
              ),
            ),
            const SizedBox(width: 12),
              SmoothAppearAnimation(
                delayMs: 120,
                slideX: 24,
                slideY: 24,
                child: _FabButton(
                  isOpen: _isFabMenuOpen,
                  activeItem: _getActiveFabItem(),
                  onTap: _onFabTap,
                  onFingerDown: _onFabFingerDown,
                  onLongPressStart: _onFabEnterDragMode,
                  onLongPressMoveUpdate: _onFabLongPressMoveUpdate,
                  onLongPressEnd: _onFabLongPressEnd,
                  onLongPressCancel: _onFabLongPressCancel,
                ),
              ),
          ],
        ),
      ),
      ),
    );
  }
}

// ── Animated nav item ──

class _AnimatedNavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _AnimatedNavItem({
    required this.icon,
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOutCubic,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? colorScheme.secondaryContainer : Colors.transparent,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24,
                color: isSelected
                    ? colorScheme.onSecondaryContainer
                    : colorScheme.onSurfaceVariant),
            AnimatedOpacity(
              duration: const Duration(milliseconds: 150),
              opacity: isSelected ? 1.0 : 0.0,
              child: AnimatedSize(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeInOutCubic,
                alignment: Alignment.centerLeft,
                child: isSelected
                    ? Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: Text(label,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(
                                  color: colorScheme.onSecondaryContainer,
                                )),
                      )
                    : const SizedBox(width: 0, height: 24),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Animated FAB with active item display ──

class _FabButton extends StatefulWidget {
  final bool isOpen;
  final NavItemId? activeItem;
  final VoidCallback onTap;
  final VoidCallback onFingerDown;
  final void Function(LongPressStartDetails)? onLongPressStart;
  final void Function(LongPressMoveUpdateDetails)? onLongPressMoveUpdate;
  final void Function(LongPressEndDetails)? onLongPressEnd;
  final VoidCallback? onLongPressCancel;

  const _FabButton({
    required this.isOpen,
    this.activeItem,
    required this.onTap,
    required this.onFingerDown,
    this.onLongPressStart,
    this.onLongPressMoveUpdate,
    this.onLongPressEnd,
    this.onLongPressCancel,
  });

  @override
  State<_FabButton> createState() => _FabButtonState();
}

class _FabButtonState extends State<_FabButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animCtrl;

  // M3 Expressive tokens
  // Spatial (rotation, width): spring with overshoot
  static const _spatial = SpringDescription(mass: 1, stiffness: 350, damping: 22);

  @override
  void initState() {
    super.initState();
    _animCtrl = AnimationController(
      duration: const Duration(milliseconds: 300),
      value: widget.isOpen ? 1.0 : 0.0,
      vsync: this,
    );
  }

  @override
  void didUpdateWidget(_FabButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isOpen != oldWidget.isOpen) {
      _animCtrl.stop();
      if (widget.isOpen) {
        _animCtrl.animateWith(SpringSimulation(_spatial, 0, 1, 0));
      } else {
        _animCtrl.animateWith(SpringSimulation(_spatial, 1, 0, 0));
      }
    }
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    super.dispose();
  }

  // ── Instant touch state ──
  Offset? _touchDownPos;
  Timer? _holdTimer;
  bool _dragFired = false;

  void _onPointerDown(PointerDownEvent e) {
    _touchDownPos = e.position;
    _dragFired = false;
    widget.onFingerDown();
    _holdTimer = Timer(const Duration(milliseconds: 80), () {
      if (mounted && _touchDownPos != null) {
        _dragFired = true;
        widget.onLongPressStart?.call(LongPressStartDetails(
          globalPosition: e.position,
          localPosition: e.localPosition,
        ));
      }
    });
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (_touchDownPos == null) return;
    final dist = (e.position - _touchDownPos!).distance;
    if (dist > 8 && !_dragFired) {
      _holdTimer?.cancel();
      _dragFired = true;
      widget.onLongPressStart?.call(LongPressStartDetails(
        globalPosition: e.position,
        localPosition: e.localPosition,
      ));
    }
    if (_dragFired) {
      widget.onLongPressMoveUpdate?.call(LongPressMoveUpdateDetails(
        globalPosition: e.position,
        localPosition: e.localPosition,
        offsetFromOrigin: e.position - _touchDownPos!,
        localOffsetFromOrigin: Offset.zero,
      ));
    }
  }

  void _onPointerUp(PointerUpEvent e) {
    _holdTimer?.cancel();
    if (_dragFired) {
      widget.onLongPressEnd?.call(LongPressEndDetails(
        velocity: Velocity.zero,
        globalPosition: e.position,
        localPosition: e.localPosition,
      ));
    } else {
      widget.onTap();
    }
    _touchDownPos = null;
    _dragFired = false;
  }

  void _onPointerCancel(PointerCancelEvent e) {
    _holdTimer?.cancel();
    if (_dragFired) widget.onLongPressCancel?.call();
    _touchDownPos = null;
    _dragFired = false;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final value = _animCtrl.value;
    final isClosed = value == 0;
    final showLabel = isClosed && widget.activeItem != null;

    return Listener(
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: AnimatedBuilder(
        animation: _animCtrl,
        builder: (ctx, _) {
          final t = _animCtrl.value;
          final iconRotation = t * 1.5708;
          final bgColor = Color.lerp(
            colorScheme.primaryContainer,
            colorScheme.primary,
            t,
          )!;
          final fgColor = Color.lerp(
            colorScheme.onPrimaryContainer,
            colorScheme.onPrimary,
            t,
          )!;
          final iconData = t > 0
              ? Icons.close_rounded
              : (widget.activeItem?.icon ?? Icons.menu_rounded);

          return Container(
            constraints: BoxConstraints(
              minWidth: 56,
              maxWidth: showLabel ? 200 : 56,
            ),
            height: 56,
            padding: EdgeInsets.only(
              left: 14,
              right: showLabel ? 16 : 14,
            ),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.rotate(
                  angle: iconRotation,
                  child: Icon(iconData, color: fgColor, size: 28),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 350),
                  curve: Curves.easeOutBack,
                  alignment: Alignment.centerLeft,
                  child: showLabel
                      ? Padding(
                          padding: const EdgeInsets.only(left: 8),
                          child: Text(
                            widget.activeItem!.label,
                            style: Theme.of(context)
                                .textTheme
                                .bodyMedium
                                ?.copyWith(color: fgColor),
                            overflow: TextOverflow.fade,
                            maxLines: 1,
                          ),
                        )
                      : const SizedBox(width: 0, height: 28),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── Speed dial menu item with spring hover ──

class _SpeedDialItem extends StatefulWidget {
  final Animation<double> animation;
  final IconData icon;
  final String label;
  final bool isHovered;
  final VoidCallback onTap;

  const _SpeedDialItem({
    super.key,
    required this.animation,
    required this.icon,
    required this.label,
    required this.isHovered,
    required this.onTap,
  });

  @override
  State<_SpeedDialItem> createState() => _SpeedDialItemState();
}

class _SpeedDialItemState extends State<_SpeedDialItem>
    with TickerProviderStateMixin {
  late final AnimationController _spatialCtrl;
  late final AnimationController _effectCtrl;

  static const _spatial = SpringDescription(mass: 1, stiffness: 350, damping: 22);
  static const _effect = SpringDescription(mass: 1, stiffness: 350, damping: 35);

  @override
  void initState() {
    super.initState();
    _spatialCtrl = AnimationController(vsync: this);
    _effectCtrl = AnimationController(vsync: this);
  }

  @override
  void didUpdateWidget(_SpeedDialItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isHovered != oldWidget.isHovered) {
      _spatialCtrl.stop();
      _effectCtrl.stop();
      if (widget.isHovered) {
        _spatialCtrl.animateWith(SpringSimulation(_spatial, 0, 1, 0));
        _effectCtrl.animateWith(SpringSimulation(_effect, 0, 1, 0));
      } else {
        _spatialCtrl.animateWith(SpringSimulation(_spatial, 1, 0, 0));
        _effectCtrl.animateWith(SpringSimulation(_effect, 1, 0, 0));
      }
    }
  }

  @override
  void dispose() {
    _spatialCtrl.dispose();
    _effectCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: widget.animation,
      builder: (ctx, child) {
        final raw = widget.animation.value;
        final clamped = raw.clamp(0.0, 1.0);
        final overshoot = raw > 1.0 ? 1.0 + (raw - 1.0) * 0.3 : raw;
        return Opacity(
          opacity: clamped,
          child: Transform.translate(
            offset: Offset(40 * (1 - overshoot), 60 * (1 - overshoot)),
            child: Transform.scale(
              scale: 0.1 + 0.9 * overshoot,
              child: child,
            ),
          ),
        );
      },
      child: AnimatedBuilder(
        animation: Listenable.merge([_spatialCtrl, _effectCtrl]),
        builder: (ctx, child) {
          final s = _spatialCtrl.value.clamp(0.0, 1.0);
          final e = _effectCtrl.value.clamp(0.0, 1.0);
          final radius = 16.0 + s * 8.0;
          final bgColor = Color.lerp(
            colorScheme.surfaceContainerHigh,
            colorScheme.surfaceBright,
            e,
          )!;
          final shadowAlpha = 0.15 + s * 0.15;
          final blurRadius = 4.0 + s * 4.0;
          return Container(
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(radius),
              boxShadow: [
                BoxShadow(
                  color: colorScheme.shadow.withValues(alpha: shadowAlpha),
                  blurRadius: blurRadius,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(radius),
                onTap: widget.onTap,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Icon(widget.icon, size: 22, color: colorScheme.onSurface),
                      const Spacer(),
                      Text(widget.label,
                          style: Theme.of(context)
                              .textTheme
                              .bodyMedium
                              ?.copyWith(color: colorScheme.onSurface)),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
