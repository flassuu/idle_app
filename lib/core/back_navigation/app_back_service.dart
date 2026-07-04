import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:go_router/go_router.dart';

class AppBackService {
  AppBackService({
    required GoRouter router,
    required GlobalKey<NavigatorState> shellNavigatorKey,
  })  : _router = router,
        _shellNavigatorKey = shellNavigatorKey;

  final GoRouter _router;
  final GlobalKey<NavigatorState> _shellNavigatorKey;

  int _lastBackPress = 0;
  bool _isProcessing = false;

  Future<void> handleBack(BuildContext context, String exitMessage) async {
    debugPrint('===== AppBackService.handleBack START =====');
    if (_isProcessing) {
      debugPrint('===== AppBackService: already processing, skip =====');
      return;
    }
    _isProcessing = true;

    final fToast = FToast()..init(context);
    final colorScheme = Theme.of(context).colorScheme;
    final current = _router.state.uri.toString();

    try {
      final shellNav = _shellNavigatorKey.currentState;
      debugPrint('===== AppBackService: shellNav=$shellNav =====');
      if (shellNav != null) {
        debugPrint('===== AppBackService: calling shellNav.maybePop() =====');
        final didPop = await shellNav.maybePop();
        debugPrint('===== AppBackService: shellNav.maybePop returned $didPop =====');
        if (didPop) return;
      }

      debugPrint('===== AppBackService: current=$current =====');
      if (current == '/home') {
        _handleDoubleBackToExit(exitMessage, fToast, colorScheme);
      } else {
        debugPrint('===== AppBackService: go to /home =====');
        _router.go('/home');
      }
    } finally {
      _isProcessing = false;
      debugPrint('===== AppBackService.handleBack END =====');
    }
  }

  void _handleDoubleBackToExit(
      String exitMessage, FToast fToast, ColorScheme colorScheme) {
    final now = DateTime.now().millisecondsSinceEpoch;
    if (now - _lastBackPress < 2000) {
      debugPrint('===== AppBackService: second back, SystemNavigator.pop =====');
      SystemNavigator.pop();
    } else {
      debugPrint('===== AppBackService: first back, show toast =====');
      _lastBackPress = now;
      fToast.showToast(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          decoration: BoxDecoration(
            color: colorScheme.surfaceContainer,
            borderRadius: BorderRadius.circular(25),
          ),
          child: Text(
            exitMessage,
            style: TextStyle(color: colorScheme.onSurface),
          ),
        ),
        gravity: ToastGravity.BOTTOM,
        toastDuration: const Duration(seconds: 2),
      );
    }
  }
}
