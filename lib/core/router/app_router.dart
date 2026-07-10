// ── core/router/app_router.dart ──
//  all navigation logic: route definitions, tab shell with custom toolbar,
//  animated FAB (speed dial), swipe transitions, and spring physics.
//  the big blob file. refactor when it hurts.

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

// screens — kept here so go_router can build them lazily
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

// ── route builder ──
//  wraps every screen in a slide-from-right transition.
//  deep-link screens (/tasks/:id, /settings/general) live as sub-routes.
GoRoute _route(
  String path,
  Widget Function(GoRouterState) builder, {
  List<GoRoute>? subRoutes,
}) {
  return GoRoute(
    path: path,
    routes: subRoutes ?? [],
    pageBuilder: (context, state) {
      return CustomTransitionPage(
        key: ValueKey(state.matchedLocation),
        child: builder(state),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return SlideTransition(
            position:
                Tween<Offset>(
                  begin: const Offset(1, 0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeInOutCubic,
                  ),
                ),
            child: child,
          );
        },
      );
    },
  );
}

// two navigators: root (for full-screen routes like settings deep links)
// and shell (for the main tab shell — toolbar + FAB stay alive).
final _rootNavigatorKey = GlobalKey<NavigatorState>();
final _shellNavigatorKey = GlobalKey<NavigatorState>();

// just spits out route changes for debugging. remove when stable.
class _TracingObserver extends NavigatorObserver {
  @override
  void didPop(Route<dynamic> route, Route<dynamic>? previousRoute) {
    debugPrint(
      '===== OBSERVER: didPop route=${route.settings.name ?? route.settings.runtimeType} =====',
    );
  }

  @override
  void didPush(Route<dynamic> route, Route<dynamic>? previousRoute) {
    debugPrint(
      '===== OBSERVER: didPush route=${route.settings.name ?? route.settings.runtimeType} =====',
    );
  }
}

// the actual router. shell route wraps the tab shell around every page.
// initial screen is /home.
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
        _route(
          '/settings',
          (_) => const SettingsScreen(),
          subRoutes: [
            _route('general', (_) => const GeneralSettingsScreen()),
            _route('navbar', (_) => const NavBarSettingsScreen()),
            _route('appearance', (_) => const AppearanceScreen()),
            _route('backup', (_) => const BackupRestoreScreen()),
          ],
        ),
        _route(
          '/tasks/:id',
          (state) => TodoDetailScreen(id: state.pathParameters['id']!),
        ),
        _route(
          '/habits/:id',
          (state) => HabitDetailScreen(id: state.pathParameters['id']!),
        ),
        _route('/tasks/categories', (_) => const CategoryManagerScreen()),
      ],
    ),
  ],
);

// static hooks so external widgets (dashboard tiles, etc.) can trigger
// navigation without needing a BuildContext or riverpod ref.
abstract final class ShellController {
  static void Function(int index)? _goToTab;
  static bool anyTileDragging = false;

  static void goToTab(int index) => _goToTab?.call(index);
}

// ── _MainShell ──
//  the tab shell widget that wraps every screen.
//  owns the custom pill-shaped toolbar, the animated FAB + speed dial,
//  the swipe-to-navigate gesture, and the slide-transition capture system.
//
//  this is a ConsumerStatefulWidget so it can react to navToolbarProvider
//  and navFabProvider (user-customisable toolbar/fab items).

class _MainShell extends ConsumerStatefulWidget {
  final Widget child;
  const _MainShell({required this.child});

  @override
  ConsumerState<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends ConsumerState<_MainShell>
    with TickerProviderStateMixin {
  // ── speed dial animation timing ──
  // items appear bottom-to-top with a stagger. 40ms gap, 200ms each,
  // total 300ms envelope.
  static const _fabStaggerMs = 40;
  static const _fabItemAnimMs = 200;
  static const _fabTotalMs = 300;

  // minimum horizontal drag distance to trigger navigation
  static const _swipeThreshold = 30.0;

  // screen-capture slide transition duration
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

  // ── helpers ──

  // maps a NavItemId (enum) to its go_router path.
  // used everywhere to figure out where we are and where we're going.
  String _routeForItem(NavItemId item) {
    switch (item) {
      case NavItemId.tasks:
        return '/tasks';
      case NavItemId.habits:
        return '/habits';
      case NavItemId.home:
        return '/home';
      case NavItemId.projects:
        return '/projects';
      case NavItemId.pomodoro:
        return '/pomodoro';
      case NavItemId.addictions:
        return '/addictions';
      case NavItemId.stats:
        return '/stats';
      case NavItemId.settings:
        return '/settings';
    }
  }

  // which direction should the slide transition go?
  // left = new screen slides in from the right (forward nav).
  // right = new screen slides in from the left (back nav).
  String _transitionDirection(NavItemId target) {
    final currentPath = GoRouterState.of(context).uri.toString();
    final order = [
      ...ref.read(navToolbarProvider),
      ...ref.read(navFabProvider),
    ];
    final fromIdx = order.indexWhere((e) => _routeForItem(e) == currentPath);
    final toIdx = order.indexOf(target);
    if (fromIdx < 0 || toIdx < 0) return 'left';
    return toIdx > fromIdx ? 'left' : 'right';
  }

  // ── screen capture + slide transition ──

  // takes a screenshot of the current screen (via RepaintBoundary),
  // navigates to the new route, then plays a SlideTransition that scrolls
  // the old screenshot off and the new page in. 300ms, easeInOutCubic.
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

  // ── navigation triggers ──

  // called from toolbar taps, speed-dial items, and ShellController.goToTab.
  // bails if already on that route.
  void _navigateTo(NavItemId item) {
    final route = _routeForItem(item);
    final currentPath = GoRouterState.of(context).uri.toString();
    if (route == currentPath) return;
    _captureAndGo(route, _transitionDirection(item));
  }

  // toolbar item tap: check not on same route, haptic, then navigate.
  void _onToolbarTap(NavItemId item) {
    final route = _routeForItem(item);
    final currentPath = GoRouterState.of(context).uri.toString();
    if (route == currentPath) return;
    HapticFeedback.selectionClick();
    _captureAndGo(route, _transitionDirection(item));
  }

  // swipe gesture completes: figure out which item is offset steps away
  // and navigate there. offset = -1 (swipe right) or +1 (swipe left).
  // wraps around via clamp so first/last don't overshoot.
  void _swipeNavigate(int offset) {
    final order = [
      ...ref.read(navToolbarProvider),
      ...ref.read(navFabProvider),
    ];
    final currentPath = GoRouterState.of(context).uri.toString();
    final fromIdx = order.indexWhere((e) => _routeForItem(e) == currentPath);
    if (fromIdx < 0) return;
    final toIdx = (fromIdx + offset).clamp(0, order.length - 1);
    if (toIdx == fromIdx) return;
    final dir = toIdx > fromIdx ? 'left' : 'right';
    _captureAndGo(_routeForItem(order[toIdx]), dir);
  }

  // ── toolbar swipe / tap-to-close handlers ──
  //  raw Listener (no GestureDetector) to avoid arena conflicts with PageView.

  void _onSwipeDown(PointerDownEvent e) {
    // if fab menu is open, any toolbar touch closes it
    if (_isFabMenuOpen || _isDragSelecting) {
      _closeFabMenuSmooth();
    }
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

  // ── speed dial item animations ──
  //  staggered interval + easeOutBack for the bouncy entrance.
  //  items animate from bottom to top (reverse order).

  // initialises CurvedAnimations with staggered intervals.
  // each item gets a window: [stagger * i, stagger * i + duration] / total.
  void _initFabAnim(int count) {
    for (final a in _fabItemAnimations) {
      a.dispose();
    }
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

  // rebuilds animations if the item count changed.
  // resets menu state (forces closed) to avoid hanging mid-animation.
  void _syncFabAnimations(int count) {
    if (_fabItemAnimations.length == count) return;
    _isFabMenuOpen = false;
    _fabAnimController.stop();
    _fabAnimController.reset();
    _initFabAnim(count);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // lazy-init back service once we have a router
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

    // static hook for external code (dashboard tiles, etc.)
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

  // keeps _fabItemKeys in sync with item count without unnecessary rebuilds
  void _initFabItemKeys(int count) {
    while (_fabItemKeys.length < count) {
      _fabItemKeys.add(GlobalKey());
    }
    while (_fabItemKeys.length > count) {
      _fabItemKeys.removeLast();
    }
  }

  // ── FAB menu open / close ──

  // toggle used by the transparent overlay tap (closing)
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

  // hard close: stop + snap reset + run an action (e.g. navigate)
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

  // smooth close: let the reverse animation play out
  void _closeFabMenuSmooth() {
    HapticFeedback.lightImpact();
    _fabAnimController.stop();
    _fabAnimController.reverse();
    setState(() {
      _isFabMenuOpen = false;
      _isDragSelecting = false;
      _hoveredFabIndex = -1;
    });
  }

  // ── touch-based drag selection on FAB ──
  //  finger down opens the menu immediately (no tap delay).
  //  long press or drag enters "drag select" mode where the user can
  //  slide to a speed-dial item and lift to navigate.
  //  a Timer at 80ms converts a still finger into a long press.
  //  moving >8px also triggers drag mode.

  bool _fabWasOpenBeforeTouch = false;

  void _onFabFingerDown() {
    _fabWasOpenBeforeTouch = _isFabMenuOpen;
    if (!_isFabMenuOpen) {
      HapticFeedback.lightImpact();
      final fabCount = ref.read(navFabProvider).length;
      _syncFabAnimations(fabCount);
      _initFabItemKeys(fabCount);
      setState(() => _isFabMenuOpen = true);
      _fabAnimController.forward();
    }
  }

  // called on pointer up if no drag happened.
  // if the menu was already open before the finger went down, close it.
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

  // returns the NavItemId for the screen we're currently on,
  // or null if no fab item matches (e.g. deep settings page).
  NavItemId? _getActiveFabItem() {
    final currentPath = GoRouterState.of(context).uri.toString();
    for (final item in ref.read(navFabProvider)) {
      final route = _routeForItem(item);
      if (currentPath == route || currentPath.startsWith('$route/')) {
        return item;
      }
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

  // lift finger to navigate to the hovered item, or just close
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

  // hit-test: find which speed-dial item (by GlobalKey) is under the finger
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
    for (final a in _fabItemAnimations) {
      a.dispose();
    }
    _fabAnimController.dispose();
    _capturedImage?.dispose();
    super.dispose();
  }

  // ── toolbar builder ──
  //  pill-shaped container with animated nav items.
  //  `isSelected` checks current path for exact match or sub-route
  //  (e.g. /settings/general still highlights /settings).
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
          final route = _routeForItem(item);
          return _AnimatedNavItem(
            icon: item.icon,
            label: item.label,
            isSelected:
                currentPath == route || currentPath.startsWith('$route/'),
            onTap: () => _onToolbarTap(item),
          );
        }).toList(),
      ),
    );
  }

  // ── speed dial builder ──
  //  the floating menu of secondary nav items above the FAB.
  //  ignorePointer while hidden. stretch column with ~170px width.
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

    // ── screen body ──
    //  if we have a captured screenshot, show a slide-transition stack.
    //  otherwise wrap the child in a RepaintBoundary so we can capture it
    //  for the next transition.
    Widget body;
    if (_capturedImage != null) {
      body = Stack(
        children: [
          // old screenshot slides out to -1/+1 offset
          SlideTransition(
            position:
                Tween<Offset>(
                  begin: Offset.zero,
                  end: isLeft ? const Offset(-1.0, 0) : const Offset(1.0, 0),
                ).animate(
                  CurvedAnimation(
                    parent: _transitionCtrl,
                    curve: Curves.easeInOutCubic,
                  ),
                ),
            child: RawImage(
              image: _capturedImage!,
              fit: BoxFit.cover,
            ),
          ),
          // new page slides in from the opposite side
          SlideTransition(
            position:
                Tween<Offset>(
                  begin: isLeft ? const Offset(1.0, 0) : const Offset(-1.0, 0),
                  end: Offset.zero,
                ).animate(
                  CurvedAnimation(
                    parent: _transitionCtrl,
                    curve: Curves.easeInOutCubic,
                  ),
                ),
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
        _backService?.handleBack(
          context,
          AppLocalizations.of(context).swipeAgainToExit,
        );
      },
      child: Scaffold(
        body: Stack(
          children: [
            body,
            // transparent overlay that catches taps to close the fab menu
            // only active when menu is open and not drag-selecting
            if (!_isDragSelecting && _isFabMenuOpen)
              Positioned.fill(
                child: GestureDetector(
                  onTap: _toggleFabMenu,
                  child: Container(color: Colors.transparent),
                ),
              ),
            // speed dial menu, positioned in bottom-right above the FAB
            if (showFabMenu)
              Positioned(
                right: 12,
                bottom: 20,
                child: _buildSpeedDial(colorScheme, fabItems),
              ),
          ],
        ),
        // ── bottom navigation bar ──
        //  row = [pill toolbar + gap + fab button]
        //  the toolbar has a raw Listener for swipe (not GestureDetector —
        //  avoids arena conflicts with PageView in dashboard).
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

class _AnimatedNavItem extends StatefulWidget {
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
  State<_AnimatedNavItem> createState() => _AnimatedNavItemState();
}

// each item manages two independent spring controllers:
//  - _spatialCtrl → label width (SizeTransition), expands from centre
//  - _effectCtrl  → bg colour + icon/text colour blend
//  spatial uses a velocity toward target for overshoot (select: +5 → past 1),
//  deselect: -5 → also overshoots but in the opposite direction.
//  effect is always critically-damped (no overshoot) for a clean colour fade.
class _AnimatedNavItemState extends State<_AnimatedNavItem>
    with TickerProviderStateMixin {
  late final AnimationController _spatialCtrl;
  late final AnimationController _effectCtrl;

  static const _spatialSpring = SpringDescription(
    mass: 1,
    stiffness: 400,
    damping: 18,
  );
  static const _effectSpring = SpringDescription(
    mass: 1,
    stiffness: 400,
    damping: 30,
  );

  @override
  void initState() {
    super.initState();
    _spatialCtrl = AnimationController(
      vsync: this,
      value: widget.isSelected ? 1.0 : 0.0,
    );
    _effectCtrl = AnimationController(
      vsync: this,
      value: widget.isSelected ? 1.0 : 0.0,
    );
  }

  @override
  void didUpdateWidget(_AnimatedNavItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSelected != oldWidget.isSelected) {
      _spatialCtrl.stop();
      _effectCtrl.stop();
      if (widget.isSelected) {
        // select: velocity +5 → overshoots past target (> > <)
        _spatialCtrl.animateWith(SpringSimulation(_spatialSpring, 0, 1, 5));
        _effectCtrl.animateWith(SpringSimulation(_effectSpring, 0, 1, 0));
      } else {
        // deselect: velocity -5 → overshoots in opposite direction
        _spatialCtrl.animateWith(SpringSimulation(_spatialSpring, 1, 0, -5));
        _effectCtrl.animateWith(SpringSimulation(_effectSpring, 1, 0, 0));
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
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: Listenable.merge([_spatialCtrl, _effectCtrl]),
        builder: (ctx, _) {
          final e = _effectCtrl.value.clamp(0.0, 1.0);
          final bgColor = Color.lerp(
            Colors.transparent,
            colorScheme.secondaryContainer,
            e,
          );
          final iconColor = Color.lerp(
            colorScheme.onSurfaceVariant,
            colorScheme.onSecondaryContainer,
            e,
          )!;
          return Container(
            margin: const EdgeInsets.symmetric(vertical: 6),
            padding: const EdgeInsets.symmetric(horizontal: 6),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(widget.icon, size: 24, color: iconColor),
                const SizedBox(width: 8),
                SizeTransition(
                  sizeFactor: _spatialCtrl,
                  axis: Axis.horizontal,
                  alignment: Alignment.center,
                  child: Opacity(
                    opacity: e,
                    child: Text(
                      widget.label,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSecondaryContainer,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── animated floating action button ──
//  the main fab next to the toolbar. three layers of animation:
//    1. _animCtrl — rotation (menu ↔ close icon), bg/fg colour lerp
//    2. _pulseCtrl — subtle pulse on the icon when active item changes
//    3. _labelCtrl — label text width (SizeTransition) to show current screen name
//
//  raw Listener for touch handling (faster than GestureDetector + supports
//  custom long-press timing).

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

class _FabButtonState extends State<_FabButton> with TickerProviderStateMixin {
  // rotation + colour spring — stiff, snappy
  static const _spatial = SpringDescription(
    mass: 1,
    stiffness: 400,
    damping: 18,
  );
  // opening anticipation spring — softer, slower, more visible back-swing
  static const _anticipationSpring = SpringDescription(
    mass: 1,
    stiffness: 200,
    damping: 12,
  );

  late final AnimationController _animCtrl;
  late final AnimationController _pulseCtrl;
  late final AnimationController _labelCtrl;

  bool _prevLabelShow = false;
  String _lastLabel = '';

  @override
  void initState() {
    super.initState();
    // rotation starts at the correct end (open ↔ closed) so the first frame
    // matches the widget's isOpen prop before any animation runs.
    _animCtrl = AnimationController(
      duration: const Duration(milliseconds: 300),
      value: widget.isOpen ? 1.0 : 0.0,
      vsync: this,
    );
    _pulseCtrl = AnimationController(vsync: this);
    _labelCtrl = AnimationController(vsync: this);
    _lastLabel = widget.activeItem?.label ?? '';
    _prevLabelShow = widget.activeItem != null && !widget.isOpen;
    if (_prevLabelShow) _labelCtrl.value = 1.0;
  }

  @override
  void didUpdateWidget(_FabButton oldWidget) {
    super.didUpdateWidget(oldWidget);

    // ── FAB open / close ──
    //  opening: soft spring overshoots counter-clockwise first (< < >)
    //  closing: stiff spring overshoots past menu (> > <)
    if (widget.isOpen != oldWidget.isOpen) {
      _animCtrl.stop();
      if (widget.isOpen) {
        _animCtrl.animateWith(
          SpringSimulation(_anticipationSpring, 0, 1, -6),
        );
      } else {
        _animCtrl.animateWith(
          SpringSimulation(_spatial, 1, 0, -6),
        );
      }
    }

    // ── icon pulse on active item change ──
    //  a tiny extra rotation (0.6 rad) that decays quickly, only when
    //  the fab is closed and not mid-rotation.
    if (widget.activeItem != oldWidget.activeItem &&
        !widget.isOpen &&
        !_animCtrl.isAnimating) {
      _pulseCtrl.stop();
      _pulseCtrl.value = 0;
      _pulseCtrl.animateWith(SpringSimulation(_spatial, 0, 0, 12));
    }

    // ── fab label (screen name) ──
    //  three cases:
    //    a) label visibility changed (show / hide)       → spring in/out
    //    b) active item changed while label is visible   → dip + spring
    //    c) just update the text, no animation needed
    final nowLabel = widget.activeItem != null && !widget.isOpen;

    // case a: label appeared or disappeared
    if (nowLabel != _prevLabelShow) {
      _prevLabelShow = nowLabel;
      _labelCtrl.stop();
      if (nowLabel) {
        _lastLabel = widget.activeItem!.label;
        _labelCtrl.animateWith(SpringSimulation(_spatial, 0, 1, 0));
      } else {
        _labelCtrl.animateWith(SpringSimulation(_spatial, 1, 0, 0));
      }
    }
    // case b: same visibility, different item (e.g. swipe between screens)
    else if (widget.activeItem?.id != oldWidget.activeItem?.id &&
             widget.activeItem != null &&
             !widget.isOpen) {
      _labelCtrl.stop();
      _lastLabel = widget.activeItem!.label; // text appears immediately
      final cv = _labelCtrl.value;
      if (cv > 0.9) {
        // was fully expanded — dip to 75% then spring back with overshoot
        _labelCtrl.value = cv * 0.75;
        _labelCtrl.animateWith(
          SpringSimulation(_spatial, _labelCtrl.value, 1, 5),
        );
      } else {
        // wasn't fully expanded — just continue to 1
        _labelCtrl.animateWith(
          SpringSimulation(_spatial, cv, 1, 0),
        );
      }
    }
    // case c: no relevant change, just sync the label string
    else if (widget.activeItem != null) {
      _lastLabel = widget.activeItem!.label;
    }
  }

  @override
  void dispose() {
    _animCtrl.dispose();
    _pulseCtrl.dispose();
    _labelCtrl.dispose();
    super.dispose();
  }

  // ── instant touch state ──
  //  tracks finger position and a short timer to detect long press.
  //  80ms → converts to drag mode. 8px movement → also triggers drag.
  Offset? _touchDownPos;
  Timer? _holdTimer;
  bool _dragFired = false;

  // finger down → immediately notify parent (opens fab), start hold timer
  void _onPointerDown(PointerDownEvent e) {
    _touchDownPos = e.position;
    _dragFired = false;
    widget.onFingerDown();
    _holdTimer = Timer(const Duration(milliseconds: 80), () {
      if (mounted && _touchDownPos != null) {
        _dragFired = true;
        widget.onLongPressStart?.call(
          LongPressStartDetails(
            globalPosition: e.position,
            localPosition: e.localPosition,
          ),
        );
      }
    });
  }

  // movement > 8px triggers drag even before the timer fires
  void _onPointerMove(PointerMoveEvent e) {
    if (_touchDownPos == null) return;
    final dist = (e.position - _touchDownPos!).distance;
    if (dist > 8 && !_dragFired) {
      _holdTimer?.cancel();
      _dragFired = true;
      widget.onLongPressStart?.call(
        LongPressStartDetails(
          globalPosition: e.position,
          localPosition: e.localPosition,
        ),
      );
    }
    if (_dragFired) {
      widget.onLongPressMoveUpdate?.call(
        LongPressMoveUpdateDetails(
          globalPosition: e.position,
          localPosition: e.localPosition,
          offsetFromOrigin: e.position - _touchDownPos!,
          localOffsetFromOrigin: Offset.zero,
        ),
      );
    }
  }

  // lift finger → close fab (tap) or navigate to dragged-to item
  void _onPointerUp(PointerUpEvent e) {
    _holdTimer?.cancel();
    if (_dragFired) {
      widget.onLongPressEnd?.call(
        LongPressEndDetails(
          velocity: Velocity.zero,
          globalPosition: e.position,
          localPosition: e.localPosition,
        ),
      );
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

  // ── fab build ──
  //  the button is a container whose bg/fg lerp from primaryContainer/onPrimary
  //  (closed) to primary/onPrimary (open). the icon rotates 0→π/2 and switches
  //  from the current active item icon (or menu) to close. the label slides
  //  in from the left via SizeTransition.
  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Listener(
      onPointerDown: _onPointerDown,
      onPointerMove: _onPointerMove,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: AnimatedBuilder(
        animation: Listenable.merge([_animCtrl, _pulseCtrl, _labelCtrl]),
        builder: (ctx, _) {
          final t = _animCtrl.value;
          final pulse = _pulseCtrl.value;
          final lt = _labelCtrl.value;
          // label is visible when there's an active item AND fab is closed
          // (t < 0.5 avoids text showing during the close animation)
          final showLabel = widget.activeItem != null && t < 0.5;
          // rotation: 0 → 1.57 rad (90°). pulse adds a quick 0.6 rad tick
          // at the very start of an active-item change.
          final iconRotation = t * 1.5708 + (t < 0.015 ? pulse * 0.6 : 0);
          final iconData = t > 0.5
              ? Icons.close_rounded
              : (widget.activeItem?.icon ?? Icons.menu_rounded);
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

          return Container(
            // min 56 to match toolbar height, max 200 to prevent over-stretch
            constraints: const BoxConstraints(minWidth: 56, maxWidth: 200),
            height: 56,
            padding: const EdgeInsets.only(left: 14, right: 16),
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
                SizeTransition(
                  sizeFactor: _labelCtrl,
                  axis: Axis.horizontal,
                  alignment: Alignment.centerLeft,
                  child: Opacity(
                    // full opacity when label should show, otherwise fade
                    opacity: showLabel ? 1.0 : lt.clamp(0.0, 1.0),
                    child: Padding(
                      padding: const EdgeInsets.only(left: 8),
                      child: Text(
                        _lastLabel,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: fgColor),
                        overflow: TextOverflow.fade,
                        maxLines: 1,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

// ── speed-dial item with spring hover ──
//  each item enters with the parent's staggered animation (opacity + translate + scale).
//  hover (drag selection) is handled separately via two spring controllers:
//  _spatialCtrl — border-radius + shadow (spatial properties, can overshoot)
//  _effectCtrl  — bg colour + icon/text colour (effect, critically damped)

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

  static const _spatial = SpringDescription(
    mass: 1,
    stiffness: 400,
    damping: 18,
  );
  static const _effect = SpringDescription(
    mass: 1,
    stiffness: 400,
    damping: 30,
  );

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
    // outer layer: entrance animation (opacity + slide + scale from bottom-right)
    return AnimatedBuilder(
      animation: widget.animation,
      builder: (ctx, child) {
        final raw = widget.animation.value;
        final clamped = raw.clamp(0.0, 1.0);
        return Opacity(
          opacity: clamped,
          child: Transform.translate(
            offset: Offset(40 * (1 - raw), 60 * (1 - raw)),
            child: Transform.scale(
              scale: 0.1 + 0.9 * raw,
              child: child,
            ),
          ),
        );
      },
      // inner layer: hover state (bg colour, border radius, shadow)
      child: AnimatedBuilder(
        animation: Listenable.merge([_spatialCtrl, _effectCtrl]),
        builder: (ctx, child) {
          final s = _spatialCtrl.value.clamp(0.0, 1.0);
          final e = _effectCtrl.value.clamp(0.0, 1.0);
          final radius = 16.0 + s * 8.0;
          final bgColor = Color.lerp(
            colorScheme.surfaceContainer,
            colorScheme.secondaryContainer,
            e,
          )!;
          final itemColor = Color.lerp(
            colorScheme.onSurfaceVariant,
            colorScheme.onSecondaryContainer,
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
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  child: Row(
                    children: [
                      Icon(widget.icon, size: 22, color: itemColor),
                      const Spacer(),
                      Text(
                        widget.label,
                        style: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.copyWith(color: itemColor),
                      ),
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
