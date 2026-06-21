import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/settings/app_clock.dart';
import '../../../core/settings/app_settings.dart';
import '../../../core/settings/settings_providers.dart';
import '../../../core/settings/settings_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final themeMode = ref.watch(themeModeProvider);
    final amoled = ref.watch(amoledModeProvider);
    final fonts = ref.watch(fontSettingsProvider);
    final devMode = ref.watch(developerModeProvider);
    final customDate = ref.watch(customDateProvider);
    final locale = ref.watch(localeProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // ── Personalization ──
          Text('Personalization',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: colorScheme.primary, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),

          // Theme
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Theme', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 8),
                  SegmentedButton<ThemeMode>(
                    segments: const [
                      ButtonSegment(value: ThemeMode.system, label: Text('Auto'), icon: Icon(Icons.brightness_auto, size: 16)),
                      ButtonSegment(value: ThemeMode.light, label: Text('Light'), icon: Icon(Icons.light_mode, size: 16)),
                      ButtonSegment(value: ThemeMode.dark, label: Text('Dark'), icon: Icon(Icons.dark_mode, size: 16)),
                    ],
                    selected: {themeMode},
                    onSelectionChanged: (v) {
                      ref.read(themeModeProvider.notifier).state = v.first;
                      SettingsService.setThemeMode(v.first);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Amoled
          Card(
            child: SwitchListTile(
              secondary: Icon(Icons.contrast, color: colorScheme.primary),
              title: const Text('Amoled mode'),
              subtitle: const Text('Pure black background in dark mode'),
              value: amoled,
              onChanged: (v) {
                ref.read(amoledModeProvider.notifier).state = v;
                SettingsService.setAmoledMode(v);
              },
            ),
          ),
          const SizedBox(height: 8),

          // Fonts
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Fonts', style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 12),
                  _FontSelector(
                    label: 'Heading 1',
                    value: fonts.heading1,
                    onChanged: (i) => ref.read(fontSettingsProvider.notifier).setHeading1(i),
                  ),
                  const SizedBox(height: 8),
                  _FontSelector(
                    label: 'Heading 2',
                    value: fonts.heading2,
                    onChanged: (i) => ref.read(fontSettingsProvider.notifier).setHeading2(i),
                  ),
                  const SizedBox(height: 8),
                  _FontSelector(
                    label: 'Body',
                    value: fonts.body,
                    onChanged: (i) => ref.read(fontSettingsProvider.notifier).setBody(i),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ── Language ──
          Text('Language',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: colorScheme.primary, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.language, color: colorScheme.primary),
                  title: const Text('English'),
                  trailing: locale == null || locale.languageCode == 'en'
                      ? Icon(Icons.check, color: colorScheme.primary)
                      : null,
                  onTap: () {
                    ref.read(localeProvider.notifier).state = const Locale('en');
                    SettingsService.setLocale(const Locale('en'));
                  },
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: Icon(Icons.language, color: colorScheme.primary),
                  title: const Text('Русский'),
                  trailing: locale?.languageCode == 'ru'
                      ? Icon(Icons.check, color: colorScheme.primary)
                      : null,
                  onTap: () {
                    ref.read(localeProvider.notifier).state = const Locale('ru');
                    SettingsService.setLocale(const Locale('ru'));
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),

          // ── Preferences ──
          Text('Preferences',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: colorScheme.primary, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Start of week',
                      style: Theme.of(context).textTheme.labelLarge),
                  const SizedBox(height: 8),
                  SegmentedButton<WeekStart>(
                    segments: const [
                      ButtonSegment(value: WeekStart.monday, label: Text('Monday')),
                      ButtonSegment(value: WeekStart.sunday, label: Text('Sunday')),
                    ],
                    selected: {ref.watch(weekStartProvider)},
                    onSelectionChanged: (v) {
                      ref.read(weekStartProvider.notifier).state = v.first;
                      SettingsService.setWeekStart(v.first);
                    },
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),

          // ── Developer ──
          Text('Developer',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: colorScheme.primary, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Card(
            child: SwitchListTile(
              secondary: Icon(Icons.developer_mode, color: colorScheme.primary),
              title: const Text('Developer mode'),
              subtitle: const Text('Enable debug tools and overrides'),
              value: devMode,
              onChanged: (v) {
                ref.read(developerModeProvider.notifier).state = v;
                SettingsService.setDeveloperMode(v);
              },
            ),
          ),
          if (devMode) ...[
            const SizedBox(height: 8),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Custom date & time',
                        style: Theme.of(context).textTheme.labelLarge),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () async {
                              final date = await showDatePicker(
                                context: context,
                                initialDate: customDate ?? DateTime.now(),
                                firstDate: DateTime(2020),
                                lastDate: DateTime(2030),
                              );
                              if (date != null) {
                                ref.read(customDateProvider.notifier).state = date;
                                SettingsService.setCustomDate(date);
                              }
                            },
                            icon: const Icon(Icons.calendar_today, size: 18),
                            label: Text(customDate != null
                                ? '${customDate.day}.${customDate.month}.${customDate.year}'
                                : 'Set date'),
                          ),
                        ),
                        if (customDate != null) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              ref.read(customDateProvider.notifier).state = null;
                              SettingsService.setCustomDate(null);
                            },
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),

          // ── About ──
          Text('About',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: colorScheme.primary, fontWeight: FontWeight.w600)),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: Icon(Icons.info_outline, color: colorScheme.primary),
              title: const Text('IDLE'),
              subtitle: const Text('Version 0.4.0'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => showAboutDialog(
                context: context,
                applicationName: 'IDLE',
                applicationVersion: '0.4.0',
                applicationLegalese: '© 2026 IDLE Team',
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }
}

class _FontSelector extends StatelessWidget {
  final String label;
  final String value;
  final ValueChanged<int> onChanged;

  const _FontSelector({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final idx = fontChoices.indexWhere((f) => f.family == value).clamp(0, fontChoices.length - 1);
    return Row(
      children: [
        SizedBox(
          width: 100,
          child: Text(label, style: Theme.of(context).textTheme.bodyMedium),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: DropdownButtonFormField<int>(
            initialValue: idx,
            decoration: const InputDecoration(
              border: OutlineInputBorder(),
              isDense: true,
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            items: List.generate(fontChoices.length, (i) => DropdownMenuItem(
              value: i,
              child: Text(fontChoices[i].label, style: TextStyle(fontFamily: fontChoices[i].family)),
            )),
            onChanged: (v) {
              if (v != null) onChanged(v);
            },
          ),
        ),
      ],
    );
  }
}
