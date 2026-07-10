import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../back_navigation/app_back_service.dart';
import '../localization/app_localizations.dart';
import '../navigation/navigation_controller.dart';
import '../navigation/navigation_providers.dart';
import '../navigation/navigation_toolbar.dart';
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

  late final NavigationController _navCtrl;
  late final AnimationController _fabAnimController;
  late List<CurvedAnimation> _fabItemAnimations;
  AppBackService? _backService;

  bool _isFabMenuOpen = false;
  bool _isInNavMode = false;
  int _toolbarHighlightIndex = 0;
  int? _gesturePointer;
  double _gestureStartX = 0;
  bool _subRoute = false;
  final List<_VelSample> _vel = [];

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

  Widget _buildPage(NavItemId item) {
    switch (item) {
      case NavItemId.tasks: return const TodoListScreen();
      case NavItemId.habits: return const HabitListScreen();
      case NavItemId.home: return const HomeScreen();
      case NavItemId.projects: return const ProjectsScreen();
      case NavItemId.pomodoro: return const PomodoroScreen();
      case NavItemId.addictions: return const AddictionsScreen();
      case NavItemId.stats: return const StatsScreen();
      case NavItemId.settings: return const SettingsScreen();
    }
  }

  void _onNavSettled() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final order = [...ref.read(navToolbarProvider), ...ref.read(navFabProvider)];
      if (_navCtrl.currentIndex >= 0 && _navCtrl.currentIndex < order.length) {
        final item = order[_navCtrl.currentIndex];
        final route = _routeForItem(item);
        final currentPath = GoRouterState.of(context).uri.toString();
        if (route != currentPath) {
          context.go(route);
        }
      }
    });
  }

  void _goToItemByIndex(int index) {
    final order = [...ref.read(navToolbarProvider), ...ref.read(navFabProvider)];
    if (index < 0 || index >= order.length) return;
    final route = _routeForItem(order[index]);
    final currentPath = GoRouterState.of(context).uri.toString();
    if (route == currentPath) return;
    _navCtrl.goToPage(index);
  }

  void _onToolbarTap(int index) {
    if (_isInNavMode) return;
    HapticFeedback.selectionClick();
    _goToItemByIndex(index);
  }

  void _onLongPressStart(int index) {
    _isInNavMode = true;
    _toolbarHighlightIndex = index;
    setState(() {});
  }

  void _onLongPressMove(int index) {
    _toolbarHighlightIndex = index;
    setState(() {});
  }

  void _onLongPressEnd() {
    if (!_isInNavMode) return;
    _isInNavMode = false;
    final targetIdx = _toolbarHighlightIndex;
    if (targetIdx != _navCtrl.currentIndex) {
      _goToItemByIndex(targetIdx);
    }
    setState(() {});
  }

  void _onPointerDown(PointerDownEvent e) {
    if (_isFabMenuOpen || _isInNavMode) return;
    _gesturePointer = e.pointer;
    _gestureStartX = e.position.dx;
    _vel.clear();
  }

  void _onPointerMove(PointerMoveEvent e) {
    if (e.pointer != _gesturePointer) return;
    final dx = e.position.dx - _gestureStartX;
    _vel.add(_VelSample(e.position.dx, DateTime.now().millisecondsSinceEpoch));
    if (_vel.length > 5) _vel.removeAt(0);
    if (!_navCtrl.isDragging) {
      _navCtrl.startDrag();
    }
    _navCtrl.updateDrag(dx);
  }

  void _onPointerUp(PointerUpEvent e) {
    if (e.pointer != _gesturePointer) return;
    _gesturePointer = null;
    if (_navCtrl.isDragging) {
      double vx = 0;
      if (_vel.length >= 2) {
        final first = _vel.first;
        final last = _vel.last;
        final dt = last.time - first.time;
        if (dt > 0) vx = (last.x - first.x) / dt * 1000;
      }
      _navCtrl.endDrag(vx);
    }
    _vel.clear();
  }

  void _onPointerCancel(PointerCancelEvent e) {
    if (e.pointer != _gesturePointer) return;
    _gesturePointer = null;
    if (_navCtrl.isDragging) {
      _navCtrl.endDrag(0);
    }
    _vel.clear();
  }

  @override
  void initState() {
    super.initState();
    _navCtrl = NavigationController(
      vsync: this,
      orderLength: 1,
      initialIndex: 0,
      onTransitionCompleted: _onNavSettled,
    );

    _fabAnimController = AnimationController(
      duration: const Duration(milliseconds: _fabTotalMs),
      vsync: this,
    );
    _fabItemAnimations = [];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final order = [...ref.read(navToolbarProvider), ...ref.read(navFabProvider)];
      final currentPath = GoRouterState.of(context).uri.toString();
      final idx = navIndexForRoute(order, currentPath);
      _navCtrl.updateOrder(order.length);
      _navCtrl.jumpToPage(idx);
      _subRoute = currentPath.split('/').length > 2;
      setState(() {});
    });

    ShellController._goToTab = (int index) {
      const items = [NavItemId.tasks, NavItemId.habits, NavItemId.home];
      if (index >= 0 && index < items.length) {
        final order = [...ref.read(navToolbarProvider), ...ref.read(navFabProvider)];
        final itemIdx = order.indexOf(items[index]);
        if (itemIdx >= 0) _goToItemByIndex(itemIdx);
      }
    };
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _backService ??= AppBackService(
      router: GoRouter.of(context),
      shellNavigatorKey: _shellNavigatorKey,
    );
    final currentPath = GoRouterState.of(context).uri.toString();
    final isSub = currentPath.split('/').length > 2;
    if (isSub != _subRoute) {
      _subRoute = isSub;
      if (!isSub) {
        final order = [...ref.read(navToolbarProvider), ...ref.read(navFabProvider)];
        final idx = navIndexForRoute(order, currentPath);
        _navCtrl.jumpToPage(idx);
      }
    } else if (!isSub) {
      final order = [...ref.read(navToolbarProvider), ...ref.read(navFabProvider)];
      final idx = navIndexForRoute(order, currentPath);
      if (idx != _navCtrl.currentIndex) {
        _navCtrl.jumpToPage(idx);
      }
    }
  }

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
          curve: Curves.easeOutCubic,
        ),
      );
    });
  }

  void _syncFabAnimations(int count) {
    if (_fabItemAnimations.length == count) return;
    _isFabMenuOpen = false;
    _fabAnimController.stop();
    _fabAnimController.reset();
    _initFabAnim(count);
  }

  void _toggleFabMenu() {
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
    setState(() => _isFabMenuOpen = false);
    action?.call();
  }

  @override
  void dispose() {
    ShellController._goToTab = null;
    _navCtrl.dispose();
    for (final a in _fabItemAnimations) {
      a.dispose();
    }
    _fabAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final toolbarItems = ref.watch(navToolbarProvider);
    final fabItems = ref.watch(navFabProvider);
    final order = [...toolbarItems, ...fabItems];
    _navCtrl.updateOrder(order.length);
    _navCtrl.setPageWidth(context.size?.width ?? 400);

    _syncFabAnimations(fabItems.length);
    final showFabMenu = _fabAnimController.value > 0 || _isFabMenuOpen;
    final isTransitioning = _navCtrl.isAnimating || _navCtrl.isDragging;

    Widget pageBody;
    if (_subRoute) {
      pageBody = widget.child;
    } else {
      pageBody = AnimatedBuilder(
        animation: _navCtrl,
        builder: (ctx, _) {
          return Stack(
            children: [
              for (int i = 0; i < order.length; i++)
                Positioned.fill(
                  key: ValueKey('p$i'),
                  child: IgnorePointer(
                    ignoring: isTransitioning || i != _navCtrl.currentIndex,
                    child: RepaintBoundary(
                      child: Transform.translate(
                        offset: Offset(_navCtrl.offsetForPage(i), 0),
                        child: Transform.scale(
                          scale: _navCtrl.scaleForPage(i),
                          child: Opacity(
                            opacity: _navCtrl.opacityForPage(i),
                            child: _buildPage(order[i]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      );
      pageBody = Stack(
        children: [
          pageBody,
          Positioned.fill(
            child: Listener(
              behavior: HitTestBehavior.translucent,
              onPointerDown: _onPointerDown,
              onPointerMove: _onPointerMove,
              onPointerUp: _onPointerUp,
              onPointerCancel: _onPointerCancel,
            ),
          ),
        ],
      );
    }

    final toolbarData = NavToolbarData(
      activeIndex: _navCtrl.currentIndex,
      highlightIndex: _isInNavMode ? _toolbarHighlightIndex : null,
      isInNavMode: _isInNavMode,
      itemCount: toolbarItems.length,
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        _backService?.handleBack(
          context,
          AppLocalizations.of(context).swipeAgainToExit,
        );
      },
      child: Scaffold(
        body: Stack(
          children: [
            pageBody,
            if (showFabMenu)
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
                child: SmoothAppearAnimation(
                  delayMs: 80,
                  child: AppNavToolbar(
                    items: toolbarItems,
                    data: toolbarData,
                    onTap: _onToolbarTap,
                    onLongPressStart: _onLongPressStart,
                    onLongPressMove: _onLongPressMove,
                    onLongPressEnd: _onLongPressEnd,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              SmoothAppearAnimation(
                delayMs: 120,
                slideX: 24,
                slideY: 24,
                child: _FabButton(
                  isOpen: _isFabMenuOpen,
                  onTap: _toggleFabMenu,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSpeedDial(ColorScheme cs, List<NavItemId> items) {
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
                animation: _fabItemAnimations[i],
                icon: items[i].icon,
                label: items[i].label,
                onTap: () => _closeFabMenuThen(() => _goToItemByIndex(
                    [...ref.read(navToolbarProvider), ...ref.read(navFabProvider)]
                        .indexOf(items[i]))),
              ),
            );
          }),
        ),
      ),
    );
  }
}

class _VelSample {
  final double x;
  final int time;
  _VelSample(this.x, this.time);
}

// ── Animated FAB ──

class _FabButton extends StatefulWidget {
  final bool isOpen;
  final VoidCallback onTap;

  const _FabButton({required this.isOpen, required this.onTap});

  @override
  State<_FabButton> createState() => _FabButtonState();
}

class _FabButtonState extends State<_FabButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _rotation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 300),
      value: widget.isOpen ? 1.0 : 0.0,
      vsync: this,
    );
    _rotation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOutCubic),
    );
  }

  @override
  void didUpdateWidget(_FabButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isOpen != oldWidget.isOpen) {
      if (widget.isOpen) {
        _animController.forward();
      } else {
        _animController.reverse();
      }
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return GestureDetector(
      onTap: widget.onTap,
      child: AnimatedBuilder(
        animation: _rotation,
        builder: (ctx, _) {
          final value = _rotation.value;
          return Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Color.lerp(
                colorScheme.primaryContainer,
                colorScheme.primary,
                value,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.15),
                  blurRadius: 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Transform.rotate(
              angle: value * (3.14159 / 2),
              child: Icon(
                value > 0.5 ? Icons.close_rounded : Icons.menu_rounded,
                color: Color.lerp(
                  colorScheme.onPrimaryContainer,
                  colorScheme.onPrimary,
                  value,
                ),
                size: 28,
              ),
            ),
          );
        },
      ),
    );
  }
}

// ── Speed dial menu item ──

class _SpeedDialItem extends StatelessWidget {
  final Animation<double> animation;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _SpeedDialItem({
    required this.animation,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return AnimatedBuilder(
      animation: animation,
      builder: (ctx, child) {
        final value = animation.value;
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(40 * (1 - value), 60 * (1 - value)),
            child: Transform.scale(
              scale: 0.1 + 0.9 * value,
              child: child,
            ),
          ),
        );
      },
      child: Material(
        color: colorScheme.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(16),
        elevation: 2,
        shadowColor: colorScheme.shadow,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                Icon(icon, size: 22, color: colorScheme.onSurface),
                const Spacer(),
                Text(label,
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
  }
}
