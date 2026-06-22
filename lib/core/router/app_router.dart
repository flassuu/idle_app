import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../features/todo/ui/todo_list_screen.dart';
import '../../features/todo/ui/todo_detail_screen.dart';
import '../../features/todo/ui/category_manager_screen.dart';
import '../../features/habits/ui/habit_list_screen.dart';
import '../../features/habits/ui/habit_detail_screen.dart';
import '../../features/home/ui/home_screen.dart';
import '../../features/settings/ui/settings_screen.dart';

final GlobalKey<NavigatorState> _rootNavigator = GlobalKey<NavigatorState>();

final appRouterProvider = GoRouter(
  navigatorKey: _rootNavigator,
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => const _MainShell(),
    ),
    GoRoute(
      path: '/tasks/categories',
      parentNavigatorKey: _rootNavigator,
      builder: (_, _) => const CategoryManagerScreen(),
    ),
    GoRoute(
      path: '/tasks/:id',
      parentNavigatorKey: _rootNavigator,
      builder: (_, state) => TodoDetailScreen(
        id: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/habits/:id',
      parentNavigatorKey: _rootNavigator,
      builder: (_, state) => HabitDetailScreen(
        id: state.pathParameters['id']!,
      ),
    ),
    GoRoute(
      path: '/settings',
      parentNavigatorKey: _rootNavigator,
      builder: (_, _) => const SettingsScreen(),
    ),
  ],
);

/// Public controller for programmatic tab navigation from anywhere in the app.
abstract final class ShellController {
  static void Function(int index)? _goToPage;
  static bool anyTileDragging = false;

  static void goToTab(int index) => _goToPage?.call(index);
}

class _MainShell extends StatefulWidget {
  const _MainShell();

  @override
  State<_MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<_MainShell> {
  static const _dragSensitivity = 2.5;

  late final PageController _pageController;
  int _currentIndex = 2;
  int? _navPointer;
  double _navStartX = 0;
  double _navStartOffset = 0;
  bool _navIsDragging = false;
  double _navVelocity = 0;
  double _navLastX = 0;
  int _navLastTime = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    ShellController._goToPage = goToPage;
  }

  void goToPage(int index) {
    if (index == _currentIndex) return;
    _pageController.jumpToPage(index);
  }

  void _onNavPointerDown(PointerDownEvent e) {
    _navPointer = e.pointer;
    _navStartX = e.position.dx;
    _navStartOffset = _pageController.offset;
    _navIsDragging = false;
    _navVelocity = 0;
    _navLastX = e.position.dx;
    _navLastTime = DateTime.now().microsecondsSinceEpoch;
  }

  void _onNavPointerMove(PointerMoveEvent e) {
    if (e.pointer != _navPointer) return;
    final now = DateTime.now().microsecondsSinceEpoch;
    final dt = now - _navLastTime;
    if (dt > 0) {
      _navVelocity = (e.position.dx - _navLastX) / (dt / 1000000.0);
    }
    _navLastX = e.position.dx;
    _navLastTime = now;

    final dx = (e.position.dx - _navStartX) * _dragSensitivity;
    if (!_navIsDragging && dx.abs() > 10) _navIsDragging = true;
    if (_navIsDragging) {
      _pageController.jumpTo(
        (_navStartOffset - dx)
            .clamp(0.0, _pageController.position.maxScrollExtent),
      );
    }
  }

  void _onNavPointerUp(PointerUpEvent e) {
    if (e.pointer != _navPointer) return;
    _finishNavDrag();
  }

  void _onNavPointerCancel(PointerCancelEvent e) {
    if (e.pointer != _navPointer) return;
    _finishNavDrag();
  }

  void _finishNavDrag() {
    if (_navIsDragging) {
      int target;
      if (_navVelocity.abs() > 300) {
        target = (_currentIndex - _navVelocity.sign).round().clamp(0, 4);
      } else {
        target = _pageController.page!.round().clamp(0, 4);
      }
      _pageController.animateToPage(
        target,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
    _navPointer = null;
    _navIsDragging = false;
  }

  @override
  void dispose() {
    ShellController._goToPage = null;
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageView(
        physics: const NeverScrollableScrollPhysics(),
        controller: _pageController,
        onPageChanged: (i) => setState(() => _currentIndex = i),
        children: const [
          TodoListScreen(),
          HabitListScreen(),
          HomeScreen(),
          _PlaceholderScreen(label: 'Projects'),
          _PlaceholderScreen(label: 'Stats'),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Listener(
            onPointerDown: _onNavPointerDown,
            onPointerMove: _onNavPointerMove,
            onPointerUp: _onNavPointerUp,
            onPointerCancel: _onNavPointerCancel,
            child: NavigationBar(
              selectedIndex: _currentIndex,
              onDestinationSelected: (index) => goToPage(index),
              elevation: 0,
              destinations: const [
            NavigationDestination(
              icon: Icon(Icons.checklist_outlined),
              selectedIcon: Icon(Icons.checklist),
              label: 'Tasks',
            ),
            NavigationDestination(
              icon: Icon(Icons.self_improvement_outlined),
              selectedIcon: Icon(Icons.self_improvement),
              label: 'Habits',
            ),
            NavigationDestination(
              icon: Icon(Icons.grid_view),
              selectedIcon: Icon(Icons.grid_view),
              label: 'Home',
            ),
            NavigationDestination(
              icon: Icon(Icons.folder_outlined),
              selectedIcon: Icon(Icons.folder),
              label: 'Projects',
            ),
            NavigationDestination(
              icon: Icon(Icons.bar_chart_outlined),
              selectedIcon: Icon(Icons.bar_chart),
              label: 'Stats',
            ),
          ],
        ),
        ),
        ),
      ),
    );
  }
}

class _PlaceholderScreen extends StatelessWidget {
  final String label;
  const _PlaceholderScreen({required this.label});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(label)),
      body: Center(
        child: Text(
          '$label — coming soon',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
        ),
      ),
    );
  }
}
