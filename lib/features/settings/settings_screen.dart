import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../application/game_session.dart';
import '../../domain/player.dart';
import '../shared/icons.dart';
import '../shared/widgets.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _backupController = TextEditingController();
  String? _restoreError;

  @override
  void dispose() {
    _backupController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final session = GameScope.sessionOf(context);
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final s = session.settings;
        final text = Theme.of(context).textTheme;
        void update(GameSettings next) => session.updateSettings(next);
        final hasSave = session.hasExistingSave || session.isPlaying;
        return IronScreen(
          title: 'Settings',
          child: ListView(
            children: [
              IronPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('Audio volume'),
                    Row(
                      children: [
                        Expanded(
                          child: Slider(
                            value: s.audioVolume,
                            onChanged: (v) =>
                                update(s.copyWith(audioVolume: v)),
                            semanticFormatterCallback: (v) =>
                                '${(v * 100).round()} percent',
                          ),
                        ),
                        SizedBox(
                          width: 48,
                          child: Text(
                            '${(s.audioVolume * 100).round()}%',
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Reduced motion'),
                      subtitle: const Text(
                        'Calmer camera, simpler feedback and a slower training '
                        'timing window. Progression is unchanged.',
                      ),
                      value: s.reducedMotion,
                      onChanged: (v) => update(s.copyWith(reducedMotion: v)),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Control hints'),
                      subtitle: const Text(
                        'Show control reminders in the HUD.',
                      ),
                      value: s.controlHints,
                      onChanged: (v) => update(s.copyWith(controlHints: v)),
                    ),
                    const Divider(),
                    const SectionLabel('Graphics quality'),
                    const SizedBox(height: IronSpacing.s),
                    SegmentedButton<String>(
                      segments: [
                        for (final q in GameSettings.graphicsOptions)
                          ButtonSegment(value: q, label: Text(q.toUpperCase())),
                      ],
                      selected: {s.graphicsQuality},
                      onSelectionChanged: (v) =>
                          update(s.copyWith(graphicsQuality: v.first)),
                    ),
                    Text(
                      'Applies the next time the gym loads.',
                      style: text.bodySmall?.copyWith(
                        color: IronColors.textMuted,
                      ),
                    ),
                    const Divider(),
                    const SectionLabel('Text size'),
                    Row(
                      children: [
                        Expanded(
                          child: Slider(
                            value: s.textScale,
                            min: 1,
                            max: 1.5,
                            divisions: 5,
                            onChanged: (v) => update(s.copyWith(textScale: v)),
                            semanticFormatterCallback: (v) =>
                                '${(v * 100).round()} percent',
                          ),
                        ),
                        SizedBox(
                          width: 48,
                          child: Text(
                            '${(s.textScale * 100).round()}%',
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: IronSpacing.l),
              IronPanel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SectionLabel('Save data'),
                    const SizedBox(height: IronSpacing.s),
                    Text(
                      hasSave
                          ? 'A game save exists on this device.'
                          : 'No save on this device.',
                    ),
                    const SizedBox(height: IronSpacing.m),
                    Wrap(
                      spacing: IronSpacing.s,
                      runSpacing: IronSpacing.s,
                      children: [
                        OutlinedButton(
                          onPressed: hasSave
                              ? () => _showBackup(context)
                              : null,
                          child: const Text('EXPORT JSON'),
                        ),
                        OutlinedButton(
                          onPressed: hasSave
                              ? () => _confirmReset(context)
                              : null,
                          child: const Text('RESET SAVE'),
                        ),
                      ],
                    ),
                    const Divider(),
                    const SectionLabel('Manual backup'),
                    const SizedBox(height: IronSpacing.s),
                    Text(
                      'Copy a backup somewhere safe, then paste it here to '
                      'restore progress on this device.',
                      style: text.bodySmall?.copyWith(
                        color: IronColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: IronSpacing.s),
                    TextField(
                      controller: _backupController,
                      minLines: 3,
                      maxLines: 6,
                      keyboardType: TextInputType.multiline,
                      onChanged: (_) {
                        if (_restoreError != null) {
                          setState(() => _restoreError = null);
                        }
                      },
                      decoration: InputDecoration(
                        labelText: 'Backup JSON',
                        helperText: 'Paste a backup created by Iron Ascent.',
                        errorText: _restoreError,
                      ),
                    ),
                    const SizedBox(height: IronSpacing.s),
                    OutlinedButton(
                      onPressed: () => _restoreBackup(context),
                      child: const Text('RESTORE SAVE'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showBackup(BuildContext context) async {
    final session = GameScope.sessionOf(context);
    final backup = session.exportSaveBackup();
    if (backup == null) return;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('SAVE BACKUP'),
        content: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 420),
          child: SingleChildScrollView(
            child: SelectableText(
              backup,
              style: Theme.of(
                dialogContext,
              ).textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('CLOSE'),
          ),
          FilledButton.icon(
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: backup));
              if (!dialogContext.mounted) return;
              Navigator.of(dialogContext).pop();
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(const SnackBar(content: Text('Backup copied.')));
            },
            icon: const ExcludeSemantics(child: IronIcon(IronIconKind.copy)),
            label: const Text('COPY'),
          ),
        ],
      ),
    );
  }

  Future<void> _restoreBackup(BuildContext context) async {
    final session = GameScope.sessionOf(context);
    final messenger = ScaffoldMessenger.of(context);
    final save = _parseBackup(session);
    if (save == null) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('RESTORE SAVE?'),
        content: const Text(
          'This replaces the current on-device progress and settings with '
          'the pasted backup. This cannot be undone.',
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('RESTORE'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    try {
      await session.restoreSaveBackup(save);
    } catch (error) {
      if (mounted) {
        setState(
          () => _restoreError = 'Restore could not be completed: $error',
        );
      }
      return;
    }

    if (!mounted || !messenger.mounted) return;
    _backupController.clear();
    setState(() => _restoreError = null);
    messenger.showSnackBar(
      const SnackBar(content: Text('Save restored on this device.')),
    );
  }

  SaveGame? _parseBackup(GameSession session) {
    try {
      return session.decodeSaveBackup(_backupController.text);
    } catch (error) {
      setState(() => _restoreError = '$error');
      return null;
    }
  }

  Future<void> _confirmReset(BuildContext context) async {
    final session = GameScope.sessionOf(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('RESET SAVE?'),
        content: const Text(
          'Level, XP, condition, quest progress, discoveries and Codex '
          'unlocks will be cleared. Settings and any supporter purchase '
          'are kept.',
        ),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('CANCEL'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('RESET'),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    await session.resetSave();
    if (!context.mounted) return;
    Navigator.of(context).popUntil((r) => r.settings.name == Routes.menu);
  }
}
