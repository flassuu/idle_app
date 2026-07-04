import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/backup/backup_providers.dart';
import '../../../core/backup/backup_schema.dart';
import '../../../core/backup/backup_service.dart';
import '../../../core/localization/app_localizations.dart';
import '../../../core/providers/app_providers.dart';
import '../../../shared/widgets/app_snackbar.dart';

class BackupRestoreScreen extends ConsumerWidget {
  const BackupRestoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      appBar: AppBar(title: Text(l10n.backupRestore)),
      body: ListView(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        children: [
          _SettingsCard(
            colorScheme: colorScheme,
            items: [
              _SettingsTile(
                icon: Icons.backup_rounded,
                title: l10n.exportBackup,
                subtitleText: l10n.saveAllData,
                onTap: () => _onExport(context, ref, l10n),
              ),
              _SettingsTile(
                icon: Icons.restore_rounded,
                title: l10n.restoreFromBackup,
                subtitleText: l10n.loadDataFromBackup,
                onTap: () => _onRestore(context, ref, l10n),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _SettingsCard(
            colorScheme: colorScheme,
            items: [
              _SettingsTile(
                icon: Icons.delete_forever_rounded,
                title: l10n.deleteAllData,
                subtitleText: l10n.deleteAllDataHint,
                onTap: () => _onDeleteAllData(context, ref, l10n),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Card(
            color: colorScheme.tertiaryContainer,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(
                    Icons.info_rounded,
                    color: colorScheme.onTertiaryContainer,
                    size: 24,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.warning,
                          style: textTheme.labelLarge?.copyWith(
                            color: colorScheme.onTertiaryContainer,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          l10n.backupDescription,
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onTertiaryContainer.withValues(
                              alpha: 0.8,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Future<void> _onExport(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final service = ref.read(backupServiceProvider);

    final backupJson = await service.exportBackupToString();
    final bytes = Uint8List.fromList(utf8.encode(backupJson));

    final now = DateTime.now();
    final ts =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}-${now.minute.toString().padLeft(2, '0')}-${now.second.toString().padLeft(2, '0')}';

    final result = await FilePicker.platform.saveFile(
      dialogTitle: l10n.exportBackup,
      fileName: 'idle_backup_$ts.json',
      type: FileType.custom,
      allowedExtensions: ['json'],
      bytes: bytes,
    );
    if (result == null) return;

    if (Platform.isLinux || Platform.isMacOS || Platform.isWindows) {
      try {
        await File(result).writeAsBytes(bytes);
      } catch (e) {
        if (context.mounted) {
          showAppSnackbar(context, content: Text('${l10n.backupSaved} $e'));
        }
        return;
      }
    }

    if (context.mounted) {
      showAppSnackbar(context, content: Text('${l10n.backupSaved}: $result'));
    }
  }

  Future<void> _onRestore(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final result = await FilePicker.platform.pickFiles(
      dialogTitle: l10n.selectBackupFile,
      type: FileType.custom,
      allowedExtensions: ['json'],
      withData: false,
      withReadStream: false,
    );
    if (result == null || result.files.isEmpty) return;

    final filePath = result.files.single.path;
    if (filePath == null) return;

    final service = ref.read(backupServiceProvider);
    final preview = await service.readPreview(filePath);

    if (preview == null) {
      if (context.mounted) {
        showAppSnackbar(context, content: Text(l10n.backupCorrupted));
      }
      return;
    }

    if (preview.schemaVersion > currentSchemaVersion) {
      if (context.mounted) {
        showAppSnackbar(context, content: Text(l10n.backupTooNew));
      }
      return;
    }

    if (context.mounted) {
      await _showRestoreDialog(
        context,
        ref,
        l10n,
        service,
        filePath,
        preview,
    );
  }
}

  Future<void> _showRestoreDialog(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
    BackupService service,
    String filePath,
    BackupPreview preview,
  ) async {
    final selected = <String>{...preview.sectionCounts.keys};
    final isRu = Localizations.localeOf(context).languageCode == 'ru';

    final result = await showDialog<Set<String>>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => _RestorePreviewDialog(
        l10n: l10n,
        preview: preview,
        selected: selected,
        isRu: isRu,
      ),
    );

    if (result == null || result.isEmpty) return;

    if (context.mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (_) => const PopScope(
          canPop: false,
          child: Center(
            child: Card(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    _RestoringText(),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    try {
      await service.importBackup(filePath, result);
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        showAppSnackbar(context, content: Text(l10n.restoreSuccess));
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.of(context, rootNavigator: true).pop();
        showAppSnackbar(context, content: Text('${l10n.restoreError}: $e'));
      }
    }
  }

  Future<void> _onDeleteAllData(
    BuildContext context,
    WidgetRef ref,
    AppLocalizations l10n,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => _DeleteConfirmDialog(l10n: l10n),
    );
    if (confirmed != true) return;

    final db = ref.read(appDatabaseProvider);
    try {
      await db.deleteAllPomodoroSessions();
      await db.deleteAllHabitLogs();
      await db.deleteAllBadHabitLogs();
      await db.deleteAllSubTasks();
      await db.deleteAllTasks();
      await db.deleteAllProjectSubTasks();
      await db.deleteAllProjects();
      await db.deleteAllCategories();
      await db.deleteAllHabits();
      await db.deleteAllBadHabits();

      if (context.mounted) {
        showAppSnackbar(context, content: Text(l10n.deleteAllDataSuccess));
      }
    } catch (e) {
      if (context.mounted) {
        showAppSnackbar(context, content: Text('${l10n.restoreError}: $e'));
      }
    }
  }
}

// ── "Restoring…" text uses l10n via builder closure ──

class _RestoringText extends ConsumerWidget {
  const _RestoringText();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Text(AppLocalizations.of(context).restoring);
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  DELETE ALL DATA — confirmation dialog with 3 sliders
// ═══════════════════════════════════════════════════════════════════════════

class _DeleteConfirmDialog extends StatefulWidget {
  final AppLocalizations l10n;
  const _DeleteConfirmDialog({required this.l10n});

  @override
  State<_DeleteConfirmDialog> createState() => _DeleteConfirmDialogState();
}

class _DeleteConfirmDialogState extends State<_DeleteConfirmDialog> {
  final _sliderKeys = [
    GlobalKey<_ConfirmationSliderState>(),
    GlobalKey<_ConfirmationSliderState>(),
    GlobalKey<_ConfirmationSliderState>(),
  ];

  bool _allConfirmed() =>
      _sliderKeys.every((k) => k.currentState?.confirmed ?? false);

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = widget.l10n;
    final isRu = Localizations.localeOf(context).languageCode == 'ru';

    final labels = isRu
        ? const ['Да', 'Я', 'Уверен']
        : const ['Yes', 'I\'m', 'Sure'];

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.warning_rounded, size: 48, color: Colors.red.shade600),
            const SizedBox(height: 12),
            Text(
              l10n.deleteAllDataTitle,
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              l10n.deleteAllDataWarning,
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            for (int i = 0; i < 3; i++) ...[
              _ConfirmationSlider(
                key: _sliderKeys[i],
                label: labels[i],
                onConfirmed: () {
                  HapticFeedback.mediumImpact();
                  setState(() {});
                },
              ),
              if (i < 2) const SizedBox(height: 8),
            ],
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _allConfirmed()
                    ? () => Navigator.of(context).pop(true)
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.red.shade600,
                  disabledBackgroundColor: colorScheme.surfaceContainerHighest
                      .withValues(alpha: 0.4),
                ),
                child: Text(
                  l10n.deleteButton,
                  style: TextStyle(
                    color: _allConfirmed()
                        ? Colors.white
                        : colorScheme.onSurfaceVariant.withValues(alpha: 0.3),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ConfirmationSlider extends StatefulWidget {
  final String label;
  final VoidCallback onConfirmed;

  const _ConfirmationSlider({
    super.key,
    required this.label,
    required this.onConfirmed,
  });

  @override
  State<_ConfirmationSlider> createState() => _ConfirmationSliderState();
}

class _ConfirmationSliderState extends State<_ConfirmationSlider>
    with SingleTickerProviderStateMixin {
  bool confirmed = false;
  double _dragX = 0;
  double _containerWidth = 0;
  static const _thumbSize = 46.0;
  late final AnimationController _iconAnimCtrl;

  @override
  void initState() {
    super.initState();
    _dragX = 0;
    _iconAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
  }

  @override
  void dispose() {
    _iconAnimCtrl.dispose();
    super.dispose();
  }

  void _onUpdate(double dx) {
    if (confirmed) return;
    final maxDrag = _containerWidth - _thumbSize;
    setState(() {
      _dragX = (_dragX + dx).clamp(0, maxDrag);
      if (_dragX >= maxDrag - 1) {
        _dragX = maxDrag;
        confirmed = true;
        _iconAnimCtrl.forward(from: 0.0);
        widget.onConfirmed();
      }
    });
  }

  void _onEnd() {
    if (!confirmed) {
      setState(() => _dragX = 0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return LayoutBuilder(
      builder: (context, constraints) {
        _containerWidth = constraints.maxWidth;
        final maxDrag = _containerWidth - _thumbSize;
        final progress = maxDrag > 0 ? (_dragX / maxDrag) : 0.0;
        final fillWidth = confirmed ? _containerWidth : (_dragX > 0 ? _dragX + _thumbSize / 2 : 0.0);

        return GestureDetector(
          onPanUpdate: (d) => _onUpdate(d.delta.dx),
          onPanEnd: (_) => _onEnd(),
          child: Container(
            height: 50,
            width: _containerWidth,
            decoration: BoxDecoration(
              color: colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(25),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(25),
              child: Stack(
                children: [
                  Container(
                    width: fillWidth,
                    height: _thumbSize,
                    margin: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.red.shade600.withValues(alpha: 0.5),
                      borderRadius: confirmed
                          ? BorderRadius.circular(23)
                          : BorderRadius.horizontal(
                              left: Radius.circular(23),
                            ),
                    ),
                  ),
                  Stack(
                    children: [
                      Center(
                        child: Text(
                          widget.label,
                          style: TextStyle(
                            color: colorScheme.onSurfaceVariant.withValues(
                              alpha: confirmed ? 0.8 : 0.4,
                            ),
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      ClipRect(
                        clipper: _FillTextClipper(fillWidth),
                        child: Center(
                          child: Text(
                            widget.label,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Transform.translate(
                    offset: Offset(confirmed ? maxDrag : _dragX, 0),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 100),
                      margin: const EdgeInsets.all(2),
                      width: _thumbSize,
                      height: 46,
                      decoration: BoxDecoration(
                        color: confirmed
                            ? Colors.red.shade600
                            : Color.lerp(
                                colorScheme.secondaryContainer,
                                Colors.red.shade600,
                                progress,
                              )!,
                        borderRadius: BorderRadius.circular(23),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.15),
                            blurRadius: 4,
                            offset: const Offset(1, 2),
                          ),
                        ],
                      ),
                      child: Center(
                        child: AnimatedBuilder(
                          animation: _iconAnimCtrl,
                          builder: (context, _) {
                            final curved = Curves.easeOutBack
                                .transform(_iconAnimCtrl.value);
                            final scale = confirmed
                                ? 0.3 + 0.7 * curved
                                : 1.0;
                            return Transform.scale(
                              scale: scale,
                              child: Icon(
                                confirmed
                                    ? Icons.check_rounded
                                    : Icons.arrow_forward_rounded,
                                size: 24,
                                color: confirmed
                                    ? Colors.white
                                    : Color.lerp(
                                        colorScheme.onSecondaryContainer,
                                        Colors.white,
                                        progress,
                                      ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  RESTORE PREVIEW DIALOG
// ═══════════════════════════════════════════════════════════════════════════

class _RestorePreviewDialog extends StatefulWidget {
  final AppLocalizations l10n;
  final BackupPreview preview;
  final Set<String> selected;
  final bool isRu;

  const _RestorePreviewDialog({
    required this.l10n,
    required this.preview,
    required this.selected,
    required this.isRu,
  });

  @override
  State<_RestorePreviewDialog> createState() => _RestorePreviewDialogState();
}

class _RestorePreviewDialogState extends State<_RestorePreviewDialog> {
  late Set<String> _selected;
  late bool _isRu;

  @override
  void initState() {
    super.initState();
    _selected = Set.from(widget.selected);
    _isRu = widget.isRu;
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final l10n = widget.l10n;
    final preview = widget.preview;
    final ea = preview.exportedAt.toLocal();

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.backupInfo, style: textTheme.titleLarge),
            const SizedBox(height: 12),
            if (preview.appVersion.isNotEmpty)
              _InfoRow(
                label: l10n.appVersionLabel,
                value: preview.appVersion,
                colorScheme: colorScheme,
                textTheme: textTheme,
              ),
            _InfoRow(
              label: l10n.exportedAtLabel,
              value:
                  '${ea.day.toString().padLeft(2, '0')}.${ea.month.toString().padLeft(2, '0')}.${ea.year} '
                  '${ea.hour.toString().padLeft(2, '0')}:${ea.minute.toString().padLeft(2, '0')}',
              colorScheme: colorScheme,
              textTheme: textTheme,
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: colorScheme.outlineVariant),
            const SizedBox(height: 8),
            Text(
              l10n.selectSections,
              style: textTheme.titleSmall?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: preview.sectionCounts.entries.map((entry) {
                    final section = entry.key;
                    final count = entry.value;
                    final title =
                        backupSectionTitles[section]?.call(_isRu) ?? section;
                    return CheckboxListTile(
                      value: _selected.contains(section),
                      onChanged: (v) {
                        setState(() {
                          if (v == true) {
                            _selected.add(section);
                          } else {
                            _selected.remove(section);
                          }
                        });
                      },
                      title: Text(title),
                      subtitle: Text(
                        _isRu
                            ? '$count запис${_pluralEnding(count)}'
                            : '$count entr${count == 1 ? 'y' : 'ies'}',
                      ),
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Icon(Icons.warning_rounded, size: 18, color: colorScheme.error),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    l10n.restoreWarning,
                    style: textTheme.bodySmall?.copyWith(
                      color: colorScheme.error,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.cancel),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _selected.isEmpty
                      ? null
                      : () => Navigator.of(context).pop(_selected),
                  child: Text(l10n.restore),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _pluralEnding(int n) {
    if (n % 10 == 1 && n % 100 != 11) return 'ь';
    if (n % 10 >= 2 && n % 10 <= 4 && (n % 100 < 10 || n % 100 >= 20)) {
      return 'и';
    }
    return 'ей';
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final ColorScheme colorScheme;
  final TextTheme textTheme;

  const _InfoRow({
    required this.label,
    required this.value,
    required this.colorScheme,
    required this.textTheme,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Text(
            '$label: ',
            style: textTheme.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          Text(
            value,
            style: textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════════════════
//  SHARED UI
// ═══════════════════════════════════════════════════════════════════════════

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

  const _SettingsTile({
    required this.icon,
    required this.title,
    this.subtitleText,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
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
                      child: Text(
                        subtitleText!,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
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

class _FillTextClipper extends CustomClipper<Rect> {
  final double fillWidth;
  const _FillTextClipper(this.fillWidth);

  @override
  Rect getClip(Size size) =>
      Rect.fromLTWH(2, 2, fillWidth, size.height - 4);

  @override
  bool shouldReclip(_FillTextClipper old) => old.fillWidth != fillWidth;
}
