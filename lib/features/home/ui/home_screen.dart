import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/settings/app_clock.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/settings/settings_providers.dart';
import '../../habits/models/habit.dart';
import '../../habits/providers/habit_providers.dart';
import '../../habits/repository/habit_repository.dart';
import '../../todo/models/task.dart';
import '../../../core/router/app_router.dart';
import '../../../shared/widgets/app_snackbar.dart';
import '../../../shared/widgets/smooth_appear_animation.dart';
import '../../todo/providers/todo_providers.dart';

// ── custom scroll behavior: allow overscroll on Android ──

class _BouncingBehavior extends ScrollBehavior {
  const _BouncingBehavior();
  @override
  ScrollPhysics getScrollPhysics(BuildContext context) =>
      const BouncingScrollPhysics();
}

// ── Dashboard ──

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  bool _isAddRevealed = false;
  static const _revealThreshold = 60.0;

  int? _tileDragIndex;
  int? _tilePredictedIndex;

  void _onTileDragUpdate(int index, int predictedIndex) {
    if (!mounted) return;
    if (_tileDragIndex != index || _tilePredictedIndex != predictedIndex) {
      setState(() {
        _tileDragIndex = index;
        _tilePredictedIndex = predictedIndex;
      });
    }
  }

  void _onTileDragEnd() {
    if (!mounted) return;
    setState(() {
      _tileDragIndex = null;
      _tilePredictedIndex = null;
    });
  }

  bool _onScrollNotification(ScrollNotification n) {
    if (n is ScrollUpdateNotification) {
      final overscroll = n.metrics.pixels - n.metrics.maxScrollExtent;
      if (overscroll > _revealThreshold && !_isAddRevealed) {
        HapticFeedback.lightImpact();
        setState(() => _isAddRevealed = true);
      } else if (overscroll <= 0 && _isAddRevealed) {
        setState(() => _isAddRevealed = false);
      }
    }
    return false;
  }

  Future<void> _onRefresh() async {
    await Future.delayed(const Duration(milliseconds: 300));
  }

  void _deleteTile(DashboardSection section) {
    final l10n = AppLocalizations.of(context);
    final sections = ref.read(dashboardSectionsProvider);
    final index = sections.indexOf(section);
    final title = _tileTitle(section);
    ref.read(dashboardSectionsProvider.notifier).remove(section);
    HapticFeedback.mediumImpact();
    if (!mounted) return;
    showAppSnackbar(
      context,
      content: Text('$title ${l10n.tileRemoved}'),
      onUndo: () {
        ref.read(dashboardSectionsProvider.notifier)
            .insertAt(section, index);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final sections = ref.watch(dashboardSectionsProvider);
    final now = ref.watch(appClockNowProvider);

    final hour = now.hour;
    final greeting = switch (hour) {
      < 12 => l10n.greetingMorning,
      < 17 => l10n.greetingAfternoon,
      _ => l10n.greetingEvening,
    };
    final dayNames = l10n.dayNames;
    final monthNames = l10n.monthNames;
    final dateStr =
        '${dayNames[now.weekday - 1]}, ${monthNames[now.month - 1]} ${now.day}';

    return Scaffold(
      appBar: AppBar(
        title: SmoothAppearAnimation(
          delayMs: 50,
          slideY: -8,
          child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(greeting,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold)),
            Text(dateStr,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant)),
          ],
        ),
        ),
      ),
      body: SmoothAppearAnimation(
        delayMs: 120,
        slideY: 20,
        child: sections.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.widgets_outlined,
                      size: 64,
                      color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3)),
                  const SizedBox(height: 12),
                  Text(l10n.noTiles,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant)),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => _showAddSheet(context),
                    icon: const Icon(Icons.add, size: 18),
                    label: Text(l10n.addTile),
                  ),
                ],
              ),
            )
          : Stack(
              children: [
                RefreshIndicator(
                  onRefresh: _onRefresh,
                  child: NotificationListener<ScrollNotification>(
                  onNotification: _onScrollNotification,
                  child: ScrollConfiguration(
                    behavior: const _BouncingBehavior(),
                    child: ListView.builder(
                        physics: const _NoScrollDuringTileDrag(
                            parent: AlwaysScrollableScrollPhysics()),
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                        itemCount: sections.length,
                        itemBuilder: (ctx, index) {
                          final section = sections[index];
                          return SmoothAppearAnimation(
                            key: ValueKey(section),
                            delayMs: 80 + index * 40,
                            slideY: 20,
                            child: _SwipeableTile(
                            section: section,
                            index: index,
                            sectionCount: sections.length,
                            draggedIndex: _tileDragIndex,
                            predictedIndex: _tilePredictedIndex,
                            onDragUpdate: _onTileDragUpdate,
                            onDragEnd: _onTileDragEnd,
                            onDelete: () => _deleteTile(section),
                            onSettings: () =>
                                _showTileSettings(section),
                            onReorder: (i, j) => ref
                                .read(dashboardSectionsProvider.notifier)
                                .reorder(i, j),
                            child: _TileCard(
                              section: section,
                              now: now,
                            ),
                          ),
                          );
                        },
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 24,
                  child: Center(
                    child: AnimatedOpacity(
                      opacity: _isAddRevealed ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 200),
                      child: IgnorePointer(
                        ignoring: !_isAddRevealed,
                        child: AnimatedScale(
                          scale: _isAddRevealed ? 1.0 : 0.5,
                          duration: const Duration(milliseconds: 200),
                          child: FilledButton.icon(
                            onPressed: _isAddRevealed
                                ? () => _showAddSheet(context)
                                : null,
                            icon: const Icon(Icons.add),
                            label: Text(l10n.addTile),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
    );
  }

  void _showTileSettings(DashboardSection section) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    final configs = ref.read(tileConfigProvider);
    final config = configs[section] ?? const TileConfig();
    int? selectedColor = config.color;
    bool isAuto = config.height == null;
    double heightValue = config.height ?? 300;

    showModalBottomSheet(
      context: context,
      constraints: const BoxConstraints(maxWidth: 520),
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: SingleChildScrollView(
              child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(section.icon,
                        size: 28, color: colorScheme.primary),
                    const SizedBox(width: 12),
                    Text(_tileTitle(section),
                        style: Theme.of(context).textTheme.titleLarge),
                  ],
                ),
                const SizedBox(height: 20),
                // Color tint
                Text(l10n.colorTint,
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    GestureDetector(
                      onTap: () =>
                          setSheetState(() => selectedColor = null),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border:
                              Border.all(color: colorScheme.outline),
                          color: selectedColor == null
                              ? colorScheme.primaryContainer
                              : null,
                        ),
                        child: selectedColor == null
                            ? Icon(Icons.close,
                                size: 16,
                                color: colorScheme.onPrimaryContainer)
                            : null,
                      ),
                    ),
                    ..._tileColors.map((c) => GestureDetector(
                      onTap: () =>
                          setSheetState(() => selectedColor = c),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: Color(c),
                          shape: BoxShape.circle,
                          border: selectedColor == c
                              ? Border.all(
                                  color: Colors.white, width: 3)
                              : null,
                          boxShadow: selectedColor == c
                              ? [
                                  BoxShadow(
                                    color: Color(c)
                                        .withValues(alpha: 0.5),
                                    blurRadius: 8,
                                  )
                                ]
                              : null,
                        ),
                      ),
                    )),
                  ],
                ),
                const SizedBox(height: 20),
                // Tile height
                Text(l10n.tileHeight,
                    style: Theme.of(context).textTheme.labelLarge),
                const SizedBox(height: 8),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () => setSheetState(
                          () => isAuto = true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: isAuto
                              ? colorScheme.primaryContainer
                              : null,
                          borderRadius:
                              BorderRadius.circular(8),
                          border: Border.all(
                            color: isAuto
                                ? colorScheme.primary
                                : colorScheme.outline,
                          ),
                        ),
                        child: Text(l10n.auto,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              color: isAuto
                                  ? colorScheme
                                      .onPrimaryContainer
                                  : colorScheme
                                      .onSurface,
                            )),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Slider(
                        value: heightValue,
                        min: 50,
                        max: 600,
                        divisions: 11,
                        label: '${heightValue.round()} px',
                        onChanged: (v) => setSheetState(
                            () { isAuto = false; heightValue = v; }),
                      ),
                    ),
                    SizedBox(
                      width: 48,
                      child: Text(
                        isAuto ? l10n.auto : '${heightValue.round()}',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      final notifier =
                          ref.read(tileConfigProvider.notifier);
                      notifier.setColor(section, selectedColor);
                      notifier.setHeight(
                          section, isAuto ? null : heightValue);
                      Navigator.pop(ctx);
                    },
                    child: Text(l10n.save),
                  ),
                ),
              ],
            ),
            ),
          ),
        ),
      ),
    );
  }

  static const _tileColors = [
    0xFF7C4DFF,
    0xFFFF5252,
    0xFF4CAF50,
    0xFF2196F3,
    0xFFFF9800,
    0xFF9C27B0,
    0xFF00BCD4,
    0xFF795548,
    0xFF607D8B,
  ];

  void _showAddSheet(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final available =
        ref.read(dashboardSectionsProvider.notifier).available;
    if (available.isEmpty) {
      showAppSnackbar(context, content: Text(l10n.allTilesAdded));
      return;
    }
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(l10n.addTile,
                  style: Theme.of(context).textTheme.titleMedium),
            ),
            ...available.map((s) => ListTile(
                  leading: Icon(s.icon),
                  title: Text(_tileTitle(s)),
                  subtitle: Text(_tileSubtitle(s)),
                  onTap: () {
                    ref
                        .read(dashboardSectionsProvider.notifier)
                        .add(s);
                    Navigator.pop(ctx);
                  },
                )),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  String _tileTitle(DashboardSection s) {
    final l10n = AppLocalizations.of(context);
    return switch (s) {
      DashboardSection.tasks => l10n.tasks,
      DashboardSection.habits => l10n.habits,
      DashboardSection.pomodoro => l10n.pomodoro,
      DashboardSection.badHabits => l10n.badHabits,
      DashboardSection.statistics => l10n.statistics,
    };
  }

  String _tileSubtitle(DashboardSection s) {
    final l10n = AppLocalizations.of(context);
    return switch (s) {
      DashboardSection.tasks => l10n.todayTasks,
      DashboardSection.habits => l10n.dailyTracking,
      DashboardSection.pomodoro => l10n.comingSoon,
      DashboardSection.badHabits => l10n.comingSoon,
      DashboardSection.statistics => l10n.comingSoon,
    };
  }
}

// ── Swipeable Tile (long-press → axis lock → mode) ──
//  horizontal mode: swipe actions (delete / settings)
//  vertical mode:   reorder via DashboardSectionsNotifier.reorder()

enum _TileMode { horizontal, vertical }

class _SwipeableTile extends StatefulWidget {
  final DashboardSection section;
  final int index;
  final int sectionCount;
  final int? draggedIndex;
  final int? predictedIndex;
  final void Function(int index, int predictedIndex)? onDragUpdate;
  final VoidCallback? onDragEnd;
  final Widget child;
  final VoidCallback onDelete;
  final VoidCallback onSettings;
  final void Function(int oldIndex, int newIndex) onReorder;

  const _SwipeableTile({
    super.key,
    required this.section,
    required this.index,
    required this.sectionCount,
    this.draggedIndex,
    this.predictedIndex,
    this.onDragUpdate,
    this.onDragEnd,
    required this.child,
    required this.onDelete,
    required this.onSettings,
    required this.onReorder,
  });

  @override
  State<_SwipeableTile> createState() => _SwipeableTileState();
}

class _SwipeableTileState extends State<_SwipeableTile> {
  bool _isSelected = false;
  _TileMode? _mode;

  int? _pointerId;
  double _startX = 0;
  double _startY = 0;
  double _dragX = 0;
  double _dragY = 0;
  Timer? _longPressTimer;
  bool _longPressFired = false;

  static const _longPressMs = 300;
  static const _axisLockThreshold = 15.0;
  static const _dismissFraction = 0.22;
  bool _hapticsTriggered = false;

  @override
  void dispose() {
    _longPressTimer?.cancel();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent event) {
    if (ShellController.anyTileDragging) return;
    _pointerId = event.pointer;
    _startX = event.position.dx;
    _startY = event.position.dy;
    _dragX = 0;
    _dragY = 0;
    _isSelected = false;
    _mode = null;
    _longPressFired = false;
    _hapticsTriggered = false;

    _longPressTimer = Timer(Duration(milliseconds: _longPressMs), () {
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _isSelected = true;
        _longPressFired = true;
      });
      ShellController.anyTileDragging = true;
    });

    setState(() {});
  }

  void _onPointerMove(PointerMoveEvent event) {
    if (event.pointer != _pointerId) return;

    if (!_longPressFired) {
      final dx = (event.position.dx - _startX).abs();
      final dy = (event.position.dy - _startY).abs();
      if (dx > 10 || dy > 10) {
        _longPressTimer?.cancel();
        _finishDrag();
      }
      return;
    }

    if (_mode == null) {
      final dx = (event.position.dx - _startX).abs();
      final dy = (event.position.dy - _startY).abs();
      if (dx > _axisLockThreshold || dy > _axisLockThreshold) {
        setState(() {
          _mode = dx > dy ? _TileMode.horizontal : _TileMode.vertical;
        });
        _dragX = 0;
        _dragY = 0;
        if (_mode == _TileMode.horizontal) {
          _startX = event.position.dx;
        } else {
          _startY = event.position.dy;
        }
      }
      return;
    }

    setState(() {
      if (_mode == _TileMode.horizontal) {
        _dragX = event.position.dx - _startX;
        final width = context.size?.width ?? 400;
        final reached = _dragX.abs() > width * _dismissFraction;
        if (reached && !_hapticsTriggered) {
          HapticFeedback.mediumImpact();
          _hapticsTriggered = true;
        } else if (!reached && _hapticsTriggered) {
          HapticFeedback.mediumImpact();
          _hapticsTriggered = false;
        }
      } else {
        _dragY = event.position.dy - _startY;
        final tileH = context.size?.height ?? 200;
        final steps = (_dragY / (tileH / 3)).round();
        final predicted = (widget.index + steps)
            .clamp(0, widget.sectionCount - 1);
        widget.onDragUpdate?.call(widget.index, predicted);
      }
    });
  }

  void _onPointerUp(PointerUpEvent event) {
    if (event.pointer != _pointerId) return;
    _finishDrag();
  }

  void _onPointerCancel(PointerCancelEvent event) {
    if (event.pointer != _pointerId) return;
    _finishDrag();
  }

  void _finishDrag() {
    _longPressTimer?.cancel();
    _longPressTimer = null;
    _pointerId = null;

    bool triggersParentRebuild = false;

    if (_mode == _TileMode.horizontal) {
      final width = context.size?.width ?? 400;
      if (_dragX.abs() > width * _dismissFraction) {
        if (_dragX < 0) {
          widget.onDelete();
          triggersParentRebuild = true;
        } else {
          widget.onSettings();
        }
      }
    } else if (_mode == _TileMode.vertical) {
      final tileH = context.size?.height ?? 200;
      final steps = (_dragY / (tileH / 3)).round();
      if (steps != 0) {
        final newIndex = (widget.index + steps)
            .clamp(0, widget.sectionCount - 1);
        if (newIndex != widget.index) {
          widget.onReorder(widget.index, newIndex);
          HapticFeedback.lightImpact();
          triggersParentRebuild = true;
        }
      }
    }

    // Notify parent that drag ended (for shift cleanup)
    widget.onDragEnd?.call();

    _isSelected = false;
    ShellController.anyTileDragging = false;
    _mode = null;
    _dragX = 0;
    _dragY = 0;
    _hapticsTriggered = false;
    _longPressFired = false;

    if (mounted && !triggersParentRebuild) {
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final isHoriz = _mode == _TileMode.horizontal;
    final isVert = _mode == _TileMode.vertical;

    final Widget childContent = ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: widget.child,
    );

    // ── shift calculation for non-dragged tiles during reorder ──
    double shiftY = 0;
    final isAnyDragging = widget.draggedIndex != null;
    if (isAnyDragging && widget.index != widget.draggedIndex) {
      const tileH = 120.0;
      final dragIdx = widget.draggedIndex!;
      final predIdx = widget.predictedIndex ?? dragIdx;
      if (predIdx > dragIdx) {
        if (widget.index > dragIdx && widget.index <= predIdx) {
          shiftY = tileH;
        }
      } else if (predIdx < dragIdx) {
        if (widget.index < dragIdx && widget.index >= predIdx) {
          shiftY = -tileH;
        }
      }
    }

    // ── vertical mode: entire tile translates + proxy effects ──
    if (isVert) {
      const proxyScale = 1.05;
      const proxyRotate = 0.02;
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Listener(
          onPointerDown: _onPointerDown,
          onPointerMove: _onPointerMove,
          onPointerUp: _onPointerUp,
          onPointerCancel: _onPointerCancel,
          child: Transform(
            transform: Matrix4.translationValues(0, _dragY, 0),
            alignment: Alignment.center,
            transformHitTests: false,
            child: Transform.scale(
              scale: proxyScale,
              alignment: Alignment.center,
              child: Transform.rotate(
                angle: proxyRotate,
                child: Material(
                  elevation: 24,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      border: _isSelected
                          ? Border.all(color: colorScheme.primary, width: 2.5)
                          : null,
                    ),
                    child: childContent,
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    // ── horizontal / idle mode ──
    final Widget tileBody = Stack(
      children: [
        if (isHoriz) ...[
          if (_dragX < 0)
            Positioned.fill(
              child: Container(
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 20),
                color: colorScheme.errorContainer,
                child: Icon(Icons.delete_outline,
                    color: colorScheme.error),
              ),
            ),
          if (_dragX > 0)
            Positioned.fill(
              child: Container(
                alignment: Alignment.centerLeft,
                padding: const EdgeInsets.only(left: 20),
                color: colorScheme.primaryContainer,
                child: Icon(Icons.settings_outlined,
                    color: colorScheme.primary),
              ),
            ),
        ],
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: _isSelected
                ? Border.all(color: colorScheme.primary, width: 2.5)
                : null,
          ),
          child: isHoriz
              ? Transform(
                  transform: Matrix4.translationValues(_dragX, 0, 0),
                  alignment: Alignment.topLeft,
                  transformHitTests: false,
                  child: childContent,
                )
              : childContent,
        ),
      ],
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Listener(
        onPointerDown: _onPointerDown,
        onPointerMove: _onPointerMove,
        onPointerUp: _onPointerUp,
        onPointerCancel: _onPointerCancel,
        child: shiftY != 0
            ? Transform(
                transform: Matrix4.translationValues(0, shiftY, 0),
                alignment: Alignment.center,
                transformHitTests: false,
                child: tileBody,
              )
            : tileBody,
      ),
    );
  }
}

// ── Scroll physics that blocks vertical scroll during tile drag ──

class _NoScrollDuringTileDrag extends ScrollPhysics {
  const _NoScrollDuringTileDrag({super.parent});

  @override
  _NoScrollDuringTileDrag applyTo(ScrollPhysics? ancestor) {
    return _NoScrollDuringTileDrag(
        parent: parent?.applyTo(ancestor) ?? ancestor);
  }

  @override
  double applyPhysicsToUserOffset(ScrollMetrics position, double offset) {
    if (ShellController.anyTileDragging) return 0;
    return super.applyPhysicsToUserOffset(position, offset);
  }
}

// ── Tile Card ──

class _TileCard extends ConsumerWidget {
  final DashboardSection section;
  final DateTime now;

  const _TileCard({
    required this.section,
    required this.now,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final configs = ref.watch(tileConfigProvider);
    final config = configs[section] ?? const TileConfig();
    final tintColor = config.color != null
        ? Color(config.color!).withValues(alpha: 0.08)
        : null;

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: tintColor != null ? Clip.antiAlias : Clip.none,
      child: Container(
        constraints: config.height != null
            ? BoxConstraints(minHeight: config.height!)
            : null,
        decoration: tintColor != null
            ? BoxDecoration(color: tintColor)
            : null,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  onTap: () {
                    final tab = switch (section) {
                      DashboardSection.tasks => 0,
                      DashboardSection.habits => 1,
                      _ => null,
                    };
                    if (tab != null) ShellController.goToTab(tab);
                  },
                  child: Row(
                    children: [
                      Icon(section.icon,
                          size: 22,
                          color: colorScheme.primary),
                      const SizedBox(width: 10),
                      Text(_title(context),
                          style: Theme.of(context)
                              .textTheme
                              .titleLarge
                              ?.copyWith(fontSize: 23)),
                    ],
                  ),
                ),
              const SizedBox(height: 10),
              _buildContent(context, ref, config),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(
      BuildContext context, WidgetRef ref, TileConfig config) {
    return switch (section) {
      DashboardSection.tasks => _TasksContent(now: now),
      DashboardSection.habits =>
        _HabitsContent(now: now),
      _ => _PlaceholderContent(section: section),
    };
  }

  String _title(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return switch (section) {
      DashboardSection.tasks => l10n.tasks,
      DashboardSection.habits => l10n.habits,
      DashboardSection.pomodoro => l10n.pomodoro,
      DashboardSection.badHabits => l10n.badHabits,
      DashboardSection.statistics => l10n.statistics,
    };
  }
}

// ── Placeholder ──

class _PlaceholderContent extends StatelessWidget {
  final DashboardSection section;
  const _PlaceholderContent({required this.section});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Row(
      children: [
        Icon(Icons.construction,
            size: 14,
            color: Theme.of(context).colorScheme.onSurfaceVariant),
        const SizedBox(width: 6),
        Text(l10n.underDevelopment,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant)),
      ],
    );
  }
}

// ── Tasks Content ──

class _TasksContent extends ConsumerWidget {
  final DateTime now;

  const _TasksContent({required this.now});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final tasksAsync = ref.watch(todayTasksProvider);

    final l10n = AppLocalizations.of(context);

    return tasksAsync.when(
      data: (tasks) {
        final todayStart = DateTime(now.year, now.month, now.day);
        final todayEnd = todayStart.add(const Duration(days: 1));
        final todayTasks = tasks.where((t) {
          if (t.dueDate == null) return true;
          return t.dueDate!.isAfter(todayStart) &&
              t.dueDate!.isBefore(todayEnd);
        }).toList();

        if (todayTasks.isEmpty) {
          return Text(l10n.noTasksForToday,
              style: TextStyle(color: colorScheme.onSurfaceVariant));
        }

        final completed = todayTasks.where((t) => t.isCompleted).length;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            LinearProgressIndicator(
              value: completed / todayTasks.length,
              backgroundColor: colorScheme.surfaceContainerHighest,
              color: colorScheme.primary,
            ),
            const SizedBox(height: 6),
            Text('$completed/${todayTasks.length} ${l10n.completedFormat}',
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant)),
            const SizedBox(height: 6),
            ...todayTasks.take(5).map(
                  (task) => _TaskTile(task: task, ref: ref),
                ),
          ],
        );
      },
      error: (e, _) => Text('Error: $e'),
      loading: () => const LinearProgressIndicator(),
    );
  }
}

class _TaskTile extends ConsumerWidget {
  final Task task;
  final WidgetRef ref;
  const _TaskTile({required this.task, required this.ref});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          SizedBox(
            height: 22,
            width: 22,
            child: Checkbox(
              value: task.isCompleted,
              onChanged: (_) =>
                  ref.read(taskActionsProvider).toggle(task.id),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              task.title,
              style: TextStyle(
                fontSize: 14,
                decoration: task.isCompleted
                    ? TextDecoration.lineThrough
                    : null,
                color: task.isCompleted
                    ? colorScheme.onSurfaceVariant
                    : colorScheme.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Habits Content ──

class _HabitsContent extends ConsumerWidget {
  final DateTime now;

  const _HabitsContent({required this.now});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final habitsAsync = ref.watch(habitListProvider);

    final l10n = AppLocalizations.of(context);

    return habitsAsync.when(
      data: (habits) {
        if (habits.isEmpty) {
          return Text(l10n.noHabitsYet,
              style:
                  TextStyle(color: colorScheme.onSurfaceVariant));
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - 12) / 2;
            return Wrap(
              spacing: 8,
              runSpacing: 8,
              children: habits
                  .map((h) => SizedBox(
                        width: width,
                        child: _HabitCell(
                            habit: h, now: now),
                      ))
                  .toList(),
            );
          },
        );
      },
      error: (e, _) => Text('Error: $e'),
      loading: () => const LinearProgressIndicator(),
    );
  }
}

class _HabitCell extends ConsumerWidget {
  final Habit habit;
  final DateTime now;

  const _HabitCell({
    required this.habit,
    required this.now,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final color = habit.colorValue;
    final streak = ref.watch(habitStreakProvider(habit.id));
    final todayDone = ref.watch(habitTodayStatusProvider(habit.id));
    final logs =
        ref.watch(habitLogsProvider(habit.id)).valueOrNull ?? [];
    final completedDates = HabitRepository.completedDates(logs);
    final weekStart = ref.watch(weekStartProvider);

    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
            color: color.withValues(alpha: 0.2)),
      ),
      color: color.withValues(alpha: 0.1),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => context.push('/habits/${habit.id}'),
                    child: Row(
                      children: [
                        Container(
                          width: 25,
                          height: 25,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Icon(_habitIcon(habit.icon ?? 'favorite'),
                              color: color, size: 15),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(habit.name,
                              style: Theme.of(context)
                                  .textTheme
                                  .bodyMedium
                                  ?.copyWith(fontSize: 15),
                              maxLines: 1,
                              softWrap: false,
                              overflow: TextOverflow.fade),
                        ),
                      ],
                    ),
                  ),
                ),
                _StreakBadge(
                    streak: streak,
                    todayDone: todayDone),
              ],
            ),
            const SizedBox(height: 10),
            Center(
              child: _WeekSquares(
                completedDates: completedDates,
                color: color,
                now: now,
                habitId: habit.id,
                weekStart: weekStart,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                const Expanded(child: SizedBox()),
                _MarkButton(habitId: habit.id),
                const Expanded(child: SizedBox()),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Week Squares (7-day heatmap) ──

class _WeekSquares extends ConsumerWidget {
  final Set<DateTime> completedDates;
  final Color color;
  final DateTime now;
  final String habitId;
  final WeekStart weekStart;

  const _WeekSquares({
    required this.completedDates,
    required this.color,
    required this.now,
    required this.habitId,
    this.weekStart = WeekStart.monday,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final nowDate = DateTime(now.year, now.month, now.day);
    final weekday = nowDate.weekday;
    final firstDayOffset = weekStart.weekday;
    final firstDay = nowDate
        .subtract(Duration(days: (weekday - firstDayOffset) % 7));

    return LayoutBuilder(
      builder: (context, constraints) {
        const margin = 2.0;
        final sqSize =
            ((constraints.maxWidth - 7 * margin * 2) / 7)
                .floorToDouble()
                .clamp(10.0, 20.0);

        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(7, (i) {
            final raw = firstDay.add(Duration(days: i));
            final day = DateTime(raw.year, raw.month, raw.day);
            final isCompleted = completedDates.contains(day);
            final isToday = day == nowDate;

            return GestureDetector(
              onTap: () => ref
                  .read(habitActionsProvider)
                  .toggleDate(habitId, day),
              child: Container(
                width: sqSize,
                height: sqSize,
                margin: EdgeInsets.symmetric(horizontal: margin),
                decoration: BoxDecoration(
                  color: isCompleted
                      ? color.withValues(alpha: 0.7)
                      : null,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(
                    color: isCompleted
                        ? color
                        : isToday
                            ? colorScheme.primary
                            : colorScheme.outline
                                .withValues(alpha: 0.3),
                    width: isToday ? 2 : 1,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

// ── Mark Button ──

class _MarkButton extends ConsumerWidget {
  final String habitId;

  const _MarkButton({required this.habitId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final isCompleted =
        ref.watch(habitTodayStatusProvider(habitId));
    return SizedBox(
      height: 30,
      child: FilledButton.tonal(
        onPressed: () {
          HapticFeedback.lightImpact();
          ref.read(habitToggleTodayProvider)(habitId);
        },
        style: FilledButton.styleFrom(
          padding: EdgeInsets.zero,
          backgroundColor: isCompleted
              ? Colors.green.withValues(alpha: 0.15)
              : null,
        ),
        child: Text(
          isCompleted ? l10n.done : l10n.mark,
          style: TextStyle(
              fontSize: 15,
              color: isCompleted ? Colors.green : null),
        ),
      ),
    );
  }
}

// ── Streak Badge ──

Color _streakColor(int streak, bool todayDone) {
  if (!todayDone || streak == 0) return Colors.grey;
  if (streak <= 9) return Colors.amber;
  if (streak <= 29) return Colors.orange;
  if (streak <= 89) return Colors.deepOrange;
  return Colors.purple;
}

class _StreakBadge extends StatelessWidget {
  final int streak;
  final bool todayDone;

  const _StreakBadge({
    required this.streak,
    required this.todayDone,
  });

  @override
  Widget build(BuildContext context) {
    final streakColor = _streakColor(streak, todayDone);
    final textStr = '$streak';
    final digits = textStr.length;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      width: 27 + digits * 11.0,
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: streakColor.withValues(alpha: 0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TweenAnimationBuilder<Color?>(
            duration: const Duration(milliseconds: 500),
            tween: ColorTween(end: streakColor),
            builder: (context, color, _) => Icon(
              Icons.local_fire_department,
              size: 15,
              color: color,
            ),
          ),
          const SizedBox(width: 2),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 500),
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: streakColor,
                ),
                child: Text(
                  textStr,
                  key: ValueKey(streak),
                  maxLines: 1,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

IconData _habitIcon(String name) {
  return switch (name) {
    'favorite' => Icons.favorite,
    'thumb_up' => Icons.thumb_up,
    'star' => Icons.star,
    'bolt' => Icons.bolt,
    'directions_run' => Icons.directions_run,
    'menu_book' => Icons.menu_book,
    'water_drop' => Icons.water_drop,
    'bedtime' => Icons.bedtime,
    'coffee' => Icons.coffee,
    'fitness_center' => Icons.fitness_center,
    'self_improvement' => Icons.self_improvement,
    'health_and_safety' => Icons.health_and_safety,
    _ => Icons.favorite,
  };
}
