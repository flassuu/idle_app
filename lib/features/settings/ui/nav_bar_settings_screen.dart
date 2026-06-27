import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/settings/settings_providers.dart';
import '../../../core/settings/settings_service.dart';

class NavBarSettingsScreen extends ConsumerStatefulWidget {
  const NavBarSettingsScreen({super.key});

  @override
  ConsumerState<NavBarSettingsScreen> createState() => _NavBarSettingsScreenState();
}

class _NavBarSettingsScreenState extends ConsumerState<NavBarSettingsScreen> {
  static const _maxToolbar = 5;

  late List<NavItemId> _toolbar;
  late List<NavItemId> _fab;

  @override
  void initState() {
    super.initState();
    _toolbar = List.from(SettingsService.getNavToolbar());
    _fab = List.from(SettingsService.getNavFab());
    while (_toolbar.length > _maxToolbar) {
      _fab.insert(0, _toolbar.removeLast());
    }
  }

  void _persist() {
    SettingsService.setNavBarConfig(
      _toolbar.map((e) => e.id).toList(),
      _fab.map((e) => e.id).toList(),
    );
    ref.read(navToolbarProvider.notifier).state = List.from(_toolbar);
    ref.read(navFabProvider.notifier).state = List.from(_fab);
  }

  void _move(NavItemId item, bool toToolbar) {
    if (toToolbar) {
      _fab.remove(item);
      _toolbar.add(item);
      if (_toolbar.length > _maxToolbar) {
        final popped = _toolbar.removeLast();
        _fab.insert(0, popped);
      }
    } else {
      _toolbar.remove(item);
      _fab.insert(0, item);
    }
    setState(() {});
    _persist();
  }

  void _reorder(List<NavItemId> list, int oldIdx, int newIdx) {
    final item = list.removeAt(oldIdx);
    list.insert(newIdx, item);
    setState(() {});
    _persist();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.navigationBar)),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          _zoneChip(Icons.widgets_rounded, l10n.toolbar, _toolbar.length, _maxToolbar,
              cs.surfaceContainer, cs.onSurfaceVariant, cs, tt),
          const SizedBox(height: 4),
          _zoneChip(Icons.speed_rounded, l10n.fab, _fab.length, null,
              cs.primaryContainer, cs.onPrimaryContainer, cs, tt),
          const SizedBox(height: 24),
          _reorderCard(l10n.toolbar, _toolbar, true, cs, tt, l10n),
          const SizedBox(height: 8),
          _reorderCard(l10n.fab, _fab, false, cs, tt, l10n),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _zoneChip(IconData icon, String label, int count, int? max,
      Color bg, Color fg, ColorScheme cs, TextTheme tt) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(16)),
      child: Row(
        children: [
          Icon(icon, size: 20, color: fg),
          const SizedBox(width: 10),
          Text(label,
              style: tt.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600, color: fg)),
          const Spacer(),
          Text(max != null ? '$count/$max' : '$count',
              style: tt.labelSmall?.copyWith(color: fg.withValues(alpha: 0.7))),
        ],
      ),
    );
  }

  Widget _reorderCard(
      String label, List<NavItemId> list, bool isToolbar, ColorScheme cs, TextTheme tt, AppLocalizations l10n) {
    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Text(label,
                    style: tt.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w600)),
                const Spacer(),
                Text('${list.length} ${l10n.items}',
                    style: tt.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant.withValues(alpha: 0.5))),
              ],
            ),
          ),
          for (int i = 0; i < list.length; i++)
            _reorderItem(list[i], i, list.length, isToolbar, cs, tt, l10n),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget _reorderItem(
      NavItemId item, int index, int total, bool isToolbar, ColorScheme cs, TextTheme tt, AppLocalizations l10n) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Container(
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _move(item, !isToolbar),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Row(
              children: [
                Icon(item.icon, size: 20, color: cs.onSurfaceVariant),
                const SizedBox(width: 10),
                Expanded(child: Text(item.label, style: tt.bodyMedium)),
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_up_rounded, size: 20),
                  onPressed: index == 0
                      ? null
                      : () => _reorder(
                          isToolbar ? _toolbar : _fab, index, index - 1),
                  visualDensity: VisualDensity.compact,
                  tooltip: l10n.moveUp,
                ),
                IconButton(
                  icon: const Icon(Icons.keyboard_arrow_down_rounded, size: 20),
                  onPressed: index == total - 1
                      ? null
                      : () => _reorder(
                          isToolbar ? _toolbar : _fab, index, index + 1),
                  visualDensity: VisualDensity.compact,
                  tooltip: l10n.moveDown,
                ),
                const SizedBox(width: 4),
                Icon(
                  isToolbar
                      ? Icons.keyboard_double_arrow_down_rounded
                      : Icons.keyboard_double_arrow_up_rounded,
                  size: 18,
                  color: cs.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
