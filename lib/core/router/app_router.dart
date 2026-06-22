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
  static const _dragSensitivity = 4.0;

  late final PageController _pageController;
  int _currentIndex = 2;
  int? _bodyDragPointer;
  double _bodyDragStartX = 0;
  bool _bodyIsDragging = false;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: _currentIndex);
    ShellController._goToPage = goToPage;
  }

  void goToPage(int index) {
    if (index == _currentIndex) return;
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  void _onBodyPointerDown(PointerDownEvent event) {
    if (ShellController.anyTileDragging) return;
    _bodyDragPointer = event.pointer;
    _bodyDragStartX = event.position.dx;
    _bodyIsDragging = false;
  }

  void _onBodyPointerMove(PointerMoveEvent event) {
    if (event.pointer != _bodyDragPointer || ShellController.anyTileDragging) return;
    final dx = event.position.dx - _bodyDragStartX;
    if (!_bodyIsDragging && dx.abs() > 20) {
      _bodyIsDragging = true;
    }
    if (_bodyIsDragging) {
      final newOffset = (_pageController.offset - dx * _dragSensitivity)
          .clamp(0.0, _pageController.position.maxScrollExtent);
      _pageController.jumpTo(newOffset);
      _bodyDragStartX = event.position.dx;
    }
  }

  void _onBodyPointerUp(PointerUpEvent event) {
    if (event.pointer != _bodyDragPointer) return;
    _finishBodyDrag();
  }

  void _onBodyPointerCancel(PointerCancelEvent event) {
    if (event.pointer != _bodyDragPointer) return;
    _finishBodyDrag();
  }

  void _finishBodyDrag() {
    if (_bodyIsDragging) {
      final page = _pageController.page!.round().clamp(0, 4);
      _pageController.animateToPage(
        page,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
    _bodyDragPointer = null;
    _bodyIsDragging = false;
  }

  void _onNavDragUpdate(DragUpdateDetails details) {
    final newOffset = (_pageController.offset -
            details.delta.dx * _dragSensitivity)
        .clamp(0.0, _pageController.position.maxScrollExtent);
    _pageController.jumpTo(newOffset);
  }

  void _onNavDragEnd(DragEndDetails details) {
    final page = _pageController.page!.round().clamp(0, 4);
    _pageController.animateToPage(
      page,
      duration: const Duration(milliseconds: 200),
      curve: Curves.easeOut,
    );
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
      body: Listener(
        onPointerDown: _onBodyPointerDown,
        onPointerMove: _onBodyPointerMove,
        onPointerUp: _onBodyPointerUp,
        onPointerCancel: _onBodyPointerCancel,
        child: PageView(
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
      ),
      bottomNavigationBar: GestureDetector(
        onHorizontalDragUpdate: _onNavDragUpdate,
        onHorizontalDragEnd: _onNavDragEnd,
        child: NavigationBar(
          selectedIndex: _currentIndex,
          onDestinationSelected: (index) => goToPage(index),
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
