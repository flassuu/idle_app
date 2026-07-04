import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';

class AppSnackbar extends StatefulWidget {
  final Duration duration;
  final double bottomOffset;
  final Color backgroundColor;
  final Color foregroundColor;
  final Color accentColor;
  final Widget content;
  final VoidCallback? onUndo;
  final VoidCallback onDismissed;

  const AppSnackbar({
    super.key,
    required this.duration,
    required this.bottomOffset,
    required this.backgroundColor,
    required this.foregroundColor,
    required this.accentColor,
    required this.content,
    this.onUndo,
    required this.onDismissed,
  });

  @override
  State<AppSnackbar> createState() => _AppSnackbarState();
}

class _AppSnackbarState extends State<AppSnackbar>
    with SingleTickerProviderStateMixin {
  static const _exitOffset = 300.0;
  static const _threshold = 80.0;
  static const _entranceY = 60.0;

  late final AnimationController _controller;
  bool _dismissed = false;
  double _dragOffset = 0;
  int _exitSign = -1;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _controller.addStatusListener((status) {
      if (status == AnimationStatus.dismissed) widget.onDismissed();
    });
    _controller.forward();

    Future.delayed(widget.duration, () {
      if (mounted) _dismiss(-1);
    });
  }

  void _dismiss(int directionSign) {
    if (_dismissed) return;
    _dismissed = true;
    _exitSign = directionSign;
    setState(() {});
    _controller.reverse();
  }

  void _onDragUpdate(DragUpdateDetails details) {
    if (_dismissed) return;
    setState(() {
      _dragOffset =
          (_dragOffset + details.delta.dx).clamp(-_exitOffset, _exitOffset);
    });
  }

  void _onDragEnd(DragEndDetails details) {
    if (_dragOffset.abs() > _threshold) {
      _dismiss(_dragOffset.isNegative ? -1 : 1);
    } else {
      setState(() => _dragOffset = 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return Positioned(
      bottom: widget.bottomOffset,
      left: 12,
      right: 12,
      child: GestureDetector(
        onHorizontalDragUpdate: _onDragUpdate,
        onHorizontalDragEnd: _onDragEnd,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = _controller.value;
            final x = _dismissed
                ? _dragOffset + _exitOffset * _exitSign * (1 - t)
                : _dragOffset;
            return Transform.translate(
              offset: Offset(x, _dismissed ? 0 : _entranceY * (1 - t)),
              child: Opacity(opacity: t, child: child),
            );
          },
          child: Material(
            elevation: 6,
            borderRadius: BorderRadius.circular(16),
            color: widget.backgroundColor,
            child: SizedBox(
              height: 56,
              child: Row(
                children: [
                  const SizedBox(width: 16),
                  Expanded(
                    child: DefaultTextStyle(
                      style: textTheme.bodyLarge?.copyWith(
                        color: widget.foregroundColor,
                      ) ?? TextStyle(color: widget.foregroundColor),
                      child: widget.content,
                    ),
                  ),
                  if (widget.onUndo != null)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: widget.accentColor,
                      ),
                      onPressed: () {
                        widget.onUndo!();
                        _dismiss(-1);
                      },
                      child: Text(AppLocalizations.of(context).undo),
                    ),
                  const SizedBox(width: 4),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

void showAppSnackbar(
  BuildContext context, {
  required Widget content,
  VoidCallback? onUndo,
  Duration duration = const Duration(seconds: 3),
}) {
  final colorScheme = Theme.of(context).colorScheme;
  final bottomOffset = MediaQuery.of(context).padding.bottom + 84;
  OverlayEntry? entry;
  entry = OverlayEntry(
    builder: (_) => AppSnackbar(
      duration: duration,
      bottomOffset: bottomOffset,
      backgroundColor: colorScheme.surfaceContainer,
      foregroundColor: colorScheme.onSurface,
      accentColor: colorScheme.primary,
      content: content,
      onUndo: onUndo,
      onDismissed: () => entry?.remove(),
    ),
  );
  Overlay.of(context, rootOverlay: true).insert(entry);
}
