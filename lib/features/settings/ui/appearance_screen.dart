import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/localization/app_localizations.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/settings/settings_providers.dart';
import '../../../core/settings/settings_service.dart';

class AppearanceScreen extends ConsumerWidget {
  const AppearanceScreen({super.key});

  static const _paletteColors = [
    Color(0xFF7C4DFF), Color(0xFFE91E63), Color(0xFFF44336),
    Color(0xFFFF9800), Color(0xFFFFEB3B), Color(0xFF4CAF50),
    Color(0xFF009688), Color(0xFF2196F3), Color(0xFF3F51B5),
    Color(0xFF9C27B0), Color(0xFF795548), Color(0xFF607D8B),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final themeMode = ref.watch(themeModeProvider);
    final amoled = ref.watch(amoledModeProvider);
    final fonts = ref.watch(fontSettingsProvider);
    final seedColor = ref.watch(seedColorProvider);
    final isSeedCustom = seedColor != null;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.appearance)),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          // ── Theme ──
          _SettingsCard(
            colorScheme: colorScheme,
            items: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                child: Text(l10n.theme, style: textTheme.bodyLarge),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                child: SegmentedButton<ThemeMode>(
                  segments: [
                    ButtonSegment(value: ThemeMode.system, label: Text(l10n.system), icon: Icon(Icons.brightness_auto_rounded)),
                    ButtonSegment(value: ThemeMode.light, label: Text(l10n.light), icon: Icon(Icons.light_mode_rounded)),
                    ButtonSegment(value: ThemeMode.dark, label: Text(l10n.dark), icon: Icon(Icons.dark_mode_rounded)),
                  ],
                  selected: {themeMode},
                  onSelectionChanged: (s) {
                    final v = s.first;
                    ref.read(themeModeProvider.notifier).state = v;
                    SettingsService.setThemeMode(v);
                  },
                  showSelectedIcon: false,
                ),
              ),
              _SettingsTile(
                icon: Icons.palette_rounded,
                title: l10n.colors,
                onTap: () => _showColorsSheet(context, ref, seedColor),
                subtitleText: isSeedCustom ? l10n.custom : l10n.system,
              ),
              _SettingsTile.toggle(
                icon: Icons.contrast_rounded,
                title: l10n.amoledMode,
                subtitleText: l10n.pureBlack,
                toggleValue: amoled,
                onChanged: (v) {
                  ref.read(amoledModeProvider.notifier).state = v;
                  SettingsService.setAmoledMode(v);
                },
              ),
            ],
          ),
          const SizedBox(height: 24),
          // ── Fonts ──
          Padding(
            padding: const EdgeInsets.only(left: 4, bottom: 4),
            child: Text(
              l10n.fonts,
              style: textTheme.labelSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.5,
              ),
            ),
          ),
          const SizedBox(height: 4),
          _SettingsCard(
            colorScheme: colorScheme,
            items: [
              _FontTile(
                label: l10n.heading1,
                value: fonts.heading1,
                onChanged: (i) => ref.read(fontSettingsProvider.notifier).setHeading1(i),
              ),
              _FontTile(
                label: l10n.heading2,
                value: fonts.heading2,
                onChanged: (i) => ref.read(fontSettingsProvider.notifier).setHeading2(i),
              ),
              _FontTile(
                label: l10n.body,
                value: fonts.body,
                onChanged: (i) => ref.read(fontSettingsProvider.notifier).setBody(i),
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  void _showColorsSheet(BuildContext context, WidgetRef ref, Color? seedColor) {
    final isSeedCustom = seedColor != null;
    final l10n = AppLocalizations.of(context);
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                margin: const EdgeInsets.only(top: 12),
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Theme.of(ctx).colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                child: Row(
                  children: [
                    Text(l10n.colors, style: Theme.of(ctx).textTheme.titleLarge),
                    const Spacer(),
                    IconButton(
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: Icon(
                  Icons.check_circle,
                  color: !isSeedCustom
                      ? Theme.of(ctx).colorScheme.primary
                      : Theme.of(ctx).colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                ),
                title: Text(l10n.systemColor),
                subtitle: Text(l10n.usesWallpaperColor),
                onTap: () {
                  ref.read(seedColorProvider.notifier).state = null;
                  SettingsService.setSeedColor(null);
                  Navigator.pop(ctx);
                },
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                child: GridView.count(
                  crossAxisCount: 6,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  children: _paletteColors.map((c) {
                    final isSelected = isSeedCustom && seedColor == c;
                    return GestureDetector(
                      onTap: () {
                        ref.read(seedColorProvider.notifier).state = c;
                        SettingsService.setSeedColor(c);
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        decoration: BoxDecoration(
                          color: c,
                          shape: BoxShape.circle,
                          border: isSelected
                              ? Border.all(
                                  color: Theme.of(ctx).colorScheme.onSurface,
                                  width: 3,
                                )
                              : null,
                        ),
                        child: isSelected
                            ? Icon(Icons.check,
                                color: Theme.of(ctx).colorScheme.onSurface,
                                size: 20)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Reusable card + tile widgets ──

class _SettingsCard extends StatelessWidget {
  final ColorScheme colorScheme;
  final List<Widget> items;

  const _SettingsCard({required this.colorScheme, required this.items});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: List.generate(items.length * 2 - 1, (i) {
          if (i.isOdd) {
            return Divider(
              height: 1,
              thickness: 1,
              indent: 54,
              endIndent: 0,
              color: colorScheme.outlineVariant.withValues(alpha: 0.4),
            );
          }
          return items[i ~/ 2];
        }),
      ),
    );
  }
}

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitleText;
  final VoidCallback? onTap;
  final bool toggleValue;
  final ValueChanged<bool>? onChanged;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitleText,
    this.onTap,
  }) : toggleValue = false, onChanged = null;

  const _SettingsTile.toggle({
    required this.icon,
    required this.title,
    this.subtitleText,
    required this.toggleValue,
    required this.onChanged,
  }) : onTap = null;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    if (onChanged != null) {
      return SwitchListTile(
        secondary: Icon(icon, size: 22, color: cs.onSurfaceVariant),
        title: Text(title, style: tt.bodyLarge),
        subtitle: subtitleText != null
            ? Text(subtitleText!, style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant))
            : null,
        value: toggleValue,
        onChanged: onChanged,
      );
    }

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 22, color: cs.onSurfaceVariant),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: tt.bodyLarge),
                  if (subtitleText != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(subtitleText!,
                          style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant)),
                    ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(Icons.chevron_right, size: 20, color: cs.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}

class _FontTile extends StatelessWidget {
  final String label;
  final String value;
  final ValueChanged<int> onChanged;

  const _FontTile({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final idx = fontChoices.indexWhere((f) => f.family == value)
        .clamp(0, fontChoices.length - 1);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          SizedBox(
            width: 100,
            child: Text(label,
                style: Theme.of(context).textTheme.bodyMedium),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: DropdownButtonFormField<int>(
              initialValue: idx,
              decoration: InputDecoration(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                isDense: true,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              items: List.generate(
                fontChoices.length,
                (i) => DropdownMenuItem(
                  value: i,
                  child: Text(fontChoices[i].label,
                      style:
                          TextStyle(fontFamily: fontChoices[i].family)),
                ),
              ),
              onChanged: (v) {
                if (v != null) onChanged(v);
              },
            ),
          ),
        ],
      ),
    );
  }
}
