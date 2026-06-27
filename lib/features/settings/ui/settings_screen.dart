import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/settings/settings_providers.dart';
import '../../../core/settings/settings_service.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final locale = ref.watch(localeProvider);
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          _sectionHeader(textTheme, colorScheme, 'NAVIGATION'),
          const SizedBox(height: 4),
          _SettingsCard(
            colorScheme: colorScheme,
            items: [
              _SettingsTile(
                icon: Icons.tune_rounded,
                title: 'General',
                onTap: () => context.push('/settings/general'),
              ),
              _SettingsTile(
                icon: Icons.dashboard_rounded,
                title: 'Navigation bar',
                onTap: () => context.push('/settings/navbar'),
              ),
              _SettingsTile(
                icon: Icons.palette_rounded,
                title: 'Appearance',
                onTap: () => context.push('/settings/appearance'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _sectionHeader(textTheme, colorScheme, 'DATA'),
          const SizedBox(height: 4),
          _SettingsCard(
            colorScheme: colorScheme,
            items: [
              _SettingsTile(
                icon: Icons.backup_rounded,
                title: 'Backup and restore',
                onTap: () => context.push('/settings/backup'),
              ),
              _SettingsTile(
                icon: Icons.info_outline_rounded,
                title: 'About',
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: 'IDLE',
                  applicationVersion: '0.4.0',
                  applicationLegalese: '© 2026 IDLE Team',
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _sectionHeader(textTheme, colorScheme, 'PREFERENCES'),
          const SizedBox(height: 4),
          _SettingsCard(
            colorScheme: colorScheme,
            items: [
              _SettingsTile(
                icon: Icons.language_rounded,
                title: 'Language',
                subtitleText: locale?.languageCode == 'ru' ? 'Русский' : 'English',
                onTap: () => _showLanguageSheet(context, ref),
              ),
            ],
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _sectionHeader(TextTheme tt, ColorScheme cs, String label) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 4),
      child: Text(
        label,
        style: tt.labelSmall?.copyWith(
          color: cs.onSurfaceVariant,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  void _showLanguageSheet(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final locale = ref.read(localeProvider);
    showModalBottomSheet(
      context: context,
      useSafeArea: true,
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
                  color: colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
                child: Row(
                  children: [
                    Text(
                      'Language',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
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
                leading: Icon(Icons.check_circle,
                  color: locale == null || locale.languageCode == 'en'
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                ),
                title: const Text('English'),
                onTap: () {
                  ref.read(localeProvider.notifier).state = const Locale('en');
                  SettingsService.setLocale(const Locale('en'));
                  Navigator.pop(ctx);
                },
              ),
              ListTile(
                leading: Icon(Icons.check_circle,
                  color: locale?.languageCode == 'ru'
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                ),
                title: const Text('Русский'),
                onTap: () {
                  ref.read(localeProvider.notifier).state = const Locale('ru');
                  SettingsService.setLocale(const Locale('ru'));
                  Navigator.pop(ctx);
                },
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Settings card group ──

class _SettingsCard extends StatelessWidget {
  final ColorScheme colorScheme;
  final List<_SettingsTile> items;

  const _SettingsCard({
    required this.colorScheme,
    required this.items,
  });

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

// ── Settings tile ──

class _SettingsTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitleText;
  final VoidCallback? onTap;

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitleText,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 22, color: colorScheme.onSurfaceVariant),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(title, style: textTheme.bodyLarge),
                  if (subtitleText != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        subtitleText!,
                        style: textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (onTap != null)
              Icon(Icons.chevron_right,
                  size: 20, color: colorScheme.onSurfaceVariant),
          ],
        ),
      ),
    );
  }
}
