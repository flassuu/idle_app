import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../settings/app_settings.dart';

class NavToolbarData {
  final int activeIndex;
  final int? highlightIndex;
  final bool isInNavMode;
  final int itemCount;

  const NavToolbarData({
    required this.activeIndex,
    this.highlightIndex,
    this.isInNavMode = false,
    required this.itemCount,
  });
}

class AppNavToolbar extends StatefulWidget {
  final List<NavItemId> items;
  final NavToolbarData data;
  final ValueChanged<int> onTap;
  final ValueChanged<int> onLongPressStart;
  final ValueChanged<int> onLongPressMove;
  final VoidCallback onLongPressEnd;

  const AppNavToolbar({
    super.key,
    required this.items,
    required this.data,
    required this.onTap,
    required this.onLongPressStart,
    required this.onLongPressMove,
    required this.onLongPressEnd,
  });

  @override
  State<AppNavToolbar> createState() => _AppNavToolbarState();
}

class _AppNavToolbarState extends State<AppNavToolbar> {
  int? _lastHighlighted;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: cs.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
      ),
      child:
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onLongPressStart: (details) {
              HapticFeedback.lightImpact();
              final idx = _itemAt(details.localPosition.dx);
              if (idx != null) {
                _lastHighlighted = idx;
                widget.onLongPressStart(idx);
              }
            },
            onLongPressMoveUpdate: (details) {
              final idx = _itemAt(details.localPosition.dx);
              if (idx != null && idx != _lastHighlighted) {
                _lastHighlighted = idx;
                HapticFeedback.selectionClick();
                widget.onLongPressMove(idx);
              }
            },
            onLongPressEnd: (_) {
              widget.onLongPressEnd();
              _lastHighlighted = null;
            },
            child: Row(
              children: [
                for (int i = 0; i < widget.items.length; i++) ...[
                  if (i > 0) const Spacer(),
                  _ToolbarIcon(
                    icon: widget.items[i].icon,
                    label: widget.items[i].label,
                    isActive: i == widget.data.activeIndex,
                    isHighlighted: i == widget.data.highlightIndex,
                    isInNavMode: widget.data.isInNavMode,
                    onTap: () => widget.onTap(i),
                  ),
                  if (i < widget.items.length - 1) const Spacer(),
                ],
              ],
            ),
          ),
    );
  }

  int? _itemAt(double dx) {
    final width = context.size?.width ?? 1;
    if (width <= 0) return null;
    final itemWidth = width / widget.items.length;
    final idx = (dx / itemWidth).floor();
    if (idx >= 0 && idx < widget.items.length) return idx;
    return null;
  }
}

class _ToolbarIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool isActive;
  final bool isHighlighted;
  final bool isInNavMode;
  final VoidCallback onTap;

  const _ToolbarIcon({
    required this.icon,
    required this.label,
    required this.isActive,
    required this.isHighlighted,
    required this.isInNavMode,
    required this.onTap,
  });

  double _targetScale() {
    if (isHighlighted) return 1.0;
    if (isInNavMode) return 0.8;
    if (isActive) return 1.0;
    return 0.85;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isSelected = isActive && !isInNavMode;

    return GestureDetector(
      onTap: isInNavMode ? null : onTap,
      child: AnimatedScale(
        scale: _targetScale(),
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutBack,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeInOutCubic,
          padding: EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 10,
          ),
          decoration: BoxDecoration(
            color: isSelected
                ? cs.secondaryContainer
                : isHighlighted
                    ? cs.primaryContainer
                    : Colors.transparent,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 24,
                color: isSelected
                    ? cs.onSecondaryContainer
                    : isHighlighted
                        ? cs.onPrimaryContainer
                        : cs.onSurfaceVariant,
              ),
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 200),
                crossFadeState: isSelected
                    ? CrossFadeState.showFirst
                    : CrossFadeState.showSecond,
                firstChild: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    label,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: cs.onSecondaryContainer,
                        ),
                  ),
                ),
                secondChild: const SizedBox(width: 0, height: 20),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
