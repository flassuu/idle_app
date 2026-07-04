import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../settings/app_settings.dart';
import '../settings/settings_providers.dart';

final unifiedNavOrderProvider = Provider<List<NavItemId>>((ref) {
  final toolbar = ref.watch(navToolbarProvider);
  final fab = ref.watch(navFabProvider);
  return [...toolbar, ...fab];
});

final navItemRouteProvider = Provider<Map<NavItemId, String>>((ref) {
  return {
    NavItemId.tasks: '/tasks',
    NavItemId.home: '/home',
    NavItemId.habits: '/habits',
    NavItemId.projects: '/projects',
    NavItemId.pomodoro: '/pomodoro',
    NavItemId.addictions: '/addictions',
    NavItemId.stats: '/stats',
    NavItemId.settings: '/settings',
  };
});

final navItemScreenProvider = Provider<Map<NavItemId, Widget Function()>>((ref) {
  return {};
});

int navIndexForRoute(List<NavItemId> order, String route) {
  final map = {
    '/tasks': NavItemId.tasks,
    '/home': NavItemId.home,
    '/habits': NavItemId.habits,
    '/projects': NavItemId.projects,
    '/pomodoro': NavItemId.pomodoro,
    '/addictions': NavItemId.addictions,
    '/stats': NavItemId.stats,
    '/settings': NavItemId.settings,
  };
  final item = map[route];
  if (item == null) return 0;
  return order.indexOf(item);
}
