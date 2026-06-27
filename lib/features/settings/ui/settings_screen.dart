import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/settings/settings_providers.dart';
import '../../../core/settings/settings_service.dart';
import '../../../core/localization/app_localizations.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final locale = ref.watch(localeProvider);
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          _sectionHeader(textTheme, colorScheme, l10n.navigation),
          const SizedBox(height: 4),
          _SettingsCard(
            colorScheme: colorScheme,
            items: [
              _SettingsTile(
                icon: Icons.tune_rounded,
                title: l10n.general,
                onTap: () => context.push('/settings/general'),
              ),
              _SettingsTile(
                icon: Icons.dashboard_rounded,
                title: l10n.navigationBar,
                onTap: () => context.push('/settings/navbar'),
              ),
              _SettingsTile(
                icon: Icons.palette_rounded,
                title: l10n.appearance,
                onTap: () => context.push('/settings/appearance'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _sectionHeader(textTheme, colorScheme, l10n.data),
          const SizedBox(height: 4),
          _SettingsCard(
            colorScheme: colorScheme,
            items: [
              _SettingsTile(
                icon: Icons.backup_rounded,
                title: l10n.backupRestore,
                onTap: () => context.push('/settings/backup'),
              ),
              _SettingsTile(
                icon: Icons.info_outline_rounded,
                title: l10n.about,
                onTap: () => showAboutDialog(
                  context: context,
                  applicationName: l10n.appName,
                  applicationVersion: '0.4.0',
                  applicationLegalese: '© 2026 IDLE Team',
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _sectionHeader(textTheme, colorScheme, l10n.preferences),
          const SizedBox(height: 4),
          _SettingsCard(
            colorScheme: colorScheme,
            items: [
              _SettingsTile(
                icon: Icons.language_rounded,
                title: l10n.language,
                subtitleText: locale?.languageCode == 'ru' ? l10n.russian : l10n.english,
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
    final l10n = AppLocalizations.of(context);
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
                      l10n.language,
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
                title: Text(l10n.english),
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
                title: Text(l10n.russian),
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
