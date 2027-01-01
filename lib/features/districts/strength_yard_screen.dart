import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../application/game_session.dart';
import '../../domain/campaign.dart';
import '../../domain/districts/strength_yard_rules.dart';
import '../shared/icons.dart';
import '../shared/widgets.dart';

class StrengthYardScreen extends StatefulWidget {
  const StrengthYardScreen({super.key});

  @override
  State<StrengthYardScreen> createState() => _StrengthYardScreenState();
}

class _StrengthYardScreenState extends State<StrengthYardScreen> {
  StrengthYardRecord _record = StrengthYardRecord.initial();
  int _reps = StrengthYardRules.targetReps;
  String? _feedback;
  String? _recordIssue;
  GameSession? _session;
  bool _loadedRecord = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = GameScope.sessionOf(context);
    if (!identical(_session, session)) {
      _session?.removeListener(_onSessionChanged);
      _session = session;
      session.addListener(_onSessionChanged);
    }
    _loadRecord(session);
  }

  void _onSessionChanged() {
    final session = _session;
    if (!mounted || _loadedRecord || session == null) return;
    setState(() => _loadRecord(session));
  }

  void _loadRecord(GameSession session) {
    if (_loadedRecord || session.phase == SessionPhase.loading) return;
    _loadedRecord = true;
    final saved = session.readDistrictRecord('strength_yard');
    if (saved == null) return;
    try {
      _record = StrengthYardRecord.decode(saved);
    } on FormatException {
      _recordIssue =
          'Saved Strength Yard data could not be read and has been left '
          'unchanged. Progress writes are disabled.';
    }
  }

  @override
  void dispose() {
    _session?.removeListener(_onSessionChanged);
    super.dispose();
  }

  void _save(
    StrengthYardRecord next,
    String message, {
    CampaignActivity? campaignActivity,
  }) {
    final session = GameScope.sessionOf(context);
    if (_recordIssue != null) return;
    if (!session.isPlaying && !session.hasExistingSave) {
      setState(() {
        _feedback = 'Start or load a game to save Strength Yard progress.';
      });
      return;
    }
    try {
      session.saveDistrictRecord(
        'strength_yard',
        next.encode(),
        campaignActivity: campaignActivity,
      );
    } on StateError {
      setState(() {
        _feedback = 'Save unavailable. Start or load a game before logging.';
      });
      return;
    }
    setState(() {
      _record = next;
      _feedback = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = GameScope.sessionOf(context);
    final text = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final hasSave = session.isPlaying || session.hasExistingSave;
        final canSave = hasSave && _recordIssue == null;
        final lift = StrengthLift.fromId(_record.selectedLiftId);
        final load = StrengthYardRules.workingLoad(_record, lift);
        final warmups = StrengthYardRules.warmupRamp(load, lift.incrementKg);
        final personalRecord = _record.personalRecordsKg[lift.id];
        final recentLogs = _record.logs.reversed.take(5).toList();

        return IronScreen(
          title: 'Strength Yard',
          subtitle: 'Build load. Hit the mark. Track every rep.',
          child: ListView(
            children: [
              if (!hasSave)
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(IronSpacing.m),
                    decoration: BoxDecoration(
                      color: IronColors.fatigue.withValues(alpha: 0.12),
                      border: Border.all(
                        color: IronColors.fatigue.withValues(alpha: 0.55),
                      ),
                      borderRadius: BorderRadius.circular(IronRadius.small),
                    ),
                    child: const Text(
                      'Progress is not saved yet. Start or load a game from '
                      'the main menu to log a lift.',
                    ),
                  ),
                ),
              if (!hasSave || _recordIssue != null)
                const SizedBox(height: IronSpacing.l),
              if (_recordIssue != null)
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(IronSpacing.m),
                    decoration: BoxDecoration(
                      color: IronColors.fatigue.withValues(alpha: 0.12),
                      border: Border.all(
                        color: IronColors.fatigue.withValues(alpha: 0.55),
                      ),
                      borderRadius: BorderRadius.circular(IronRadius.small),
                    ),
                    child: Text(_recordIssue!),
                  ),
                ),
              if (_recordIssue != null) const SizedBox(height: IronSpacing.l),
              const SectionLabel('Choose your main lift'),
              const SizedBox(height: IronSpacing.s),
              SegmentedButton<StrengthLift>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(
                    value: StrengthLift.backSquat,
                    label: Text('SQUAT'),
                  ),
                  ButtonSegment(
                    value: StrengthLift.benchPress,
                    label: Text('BENCH'),
                  ),
                  ButtonSegment(
                    value: StrengthLift.deadlift,
                    label: Text('DEADLIFT'),
                  ),
                ],
                selected: {lift},
                onSelectionChanged: canSave
                    ? (selection) {
                        final selected = selection.first;
                        _save(
                          _record.copyWith(selectedLiftId: selected.id),
                          '${selected.label} selected.',
                        );
                      }
                    : null,
              ),
              const SizedBox(height: IronSpacing.l),
              IronPanel(
                accent: true,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Expanded(child: SectionLabel('Working load')),
                        Text(
                          personalRecord == null
                              ? 'PR —'
                              : 'PR ${_formatLoad(personalRecord)} kg',
                          style: text.labelLarge?.copyWith(
                            color: IronColors.accentBright,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: IronSpacing.s),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        IconButton(
                          tooltip: 'Decrease working load',
                          onPressed: canSave
                              ? () => _changeLoad(lift, -1)
                              : null,
                          icon: const ExcludeSemantics(
                            child: IronIcon(IronIconKind.decrease),
                          ),
                        ),
                        const SizedBox(width: IronSpacing.l),
                        Semantics(
                          label: 'Working load ${_formatLoad(load)} kilograms',
                          child: Text(
                            _formatLoad(load),
                            style: text.displaySmall?.copyWith(
                              fontWeight: FontWeight.w900,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: IronSpacing.s),
                        Text('kg', style: text.titleMedium),
                        const SizedBox(width: IronSpacing.l),
                        IconButton(
                          tooltip: 'Increase working load',
                          onPressed: canSave
                              ? () => _changeLoad(lift, 1)
                              : null,
                          icon: const ExcludeSemantics(
                            child: IronIcon(IronIconKind.increase),
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Load step ${_formatLoad(lift.incrementKg)} kg',
                      textAlign: TextAlign.center,
                      style: text.bodySmall?.copyWith(
                        color: IronColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: IronSpacing.l),
                    const Divider(height: 1),
                    const SizedBox(height: IronSpacing.m),
                    Row(
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              SectionLabel('Working set'),
                              SizedBox(height: IronSpacing.xs),
                              Text('Target: 5 reps'),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Fewer reps',
                          onPressed: canSave && _reps > 1
                              ? () => setState(() => _reps--)
                              : null,
                          icon: const ExcludeSemantics(
                            child: IronIcon(IronIconKind.decrease),
                          ),
                        ),
                        SizedBox(
                          width: 36,
                          child: Text(
                            '$_reps',
                            textAlign: TextAlign.center,
                            style: text.titleLarge,
                          ),
                        ),
                        IconButton(
                          tooltip: 'More reps',
                          onPressed:
                              canSave && _reps < StrengthYardRules.maxReps
                              ? () => setState(() => _reps++)
                              : null,
                          icon: const ExcludeSemantics(
                            child: IronIcon(IronIconKind.increase),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: IronSpacing.m),
                    FilledButton.icon(
                      onPressed: canSave ? () => _logSet(lift) : null,
                      icon: const ExcludeSemantics(
                        child: IronIcon(IronIconKind.check),
                      ),
                      label: const Text('LOG WORKING SET'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: IronSpacing.xl),
              const SectionLabel('Warm-up ramp'),
              const SizedBox(height: IronSpacing.xs),
              Text(
                'Move up in clean, easy sets before the work set.',
                style: text.bodySmall?.copyWith(color: IronColors.textMuted),
              ),
              const SizedBox(height: IronSpacing.s),
              for (var index = 0; index < warmups.length; index++)
                _WarmupRow(
                  index: index + 1,
                  set: warmups[index],
                  isLast: index == warmups.length - 1,
                ),
              const SizedBox(height: IronSpacing.xl),
              Row(
                children: [
                  const Expanded(child: SectionLabel('Recent lift log')),
                  Text('${_record.logs.length} SETS', style: text.labelSmall),
                ],
              ),
              const SizedBox(height: IronSpacing.s),
              if (recentLogs.isEmpty)
                Text(
                  'Your first working set will start the log.',
                  style: text.bodyMedium?.copyWith(color: IronColors.textMuted),
                )
              else
                for (final log in recentLogs)
                  _LogRow(log: log, isPersonalRecord: log.isPersonalRecord),
              if (_feedback != null) ...[
                const SizedBox(height: IronSpacing.l),
                Semantics(liveRegion: true, child: Text(_feedback!)),
              ],
              const SizedBox(height: IronSpacing.l),
            ],
          ),
        );
      },
    );
  }

  void _changeLoad(StrengthLift lift, int increments) {
    final load = StrengthYardRules.adjustWorkingLoad(_record, lift, increments);
    _save(
      StrengthYardRules.withWorkingLoad(_record, lift, load),
      'Working load set to ${_formatLoad(load)} kg.',
    );
  }

  void _logSet(StrengthLift lift) {
    final result = StrengthYardRules.logWorkingSet(
      _record,
      lift: lift,
      reps: _reps,
      recordedAt: DateTime.now(),
    );
    _save(
      result.record,
      result.isPersonalRecord
          ? 'New ${lift.label} personal record: '
                '${_formatLoad(result.record.personalRecordsKg[lift.id]!)} kg.'
          : 'Set logged. Next target: '
                '${_formatLoad(result.nextWorkingLoadKg)} kg.',
      campaignActivity: CampaignActivity.strengthSet,
    );
  }
}

class _WarmupRow extends StatelessWidget {
  const _WarmupRow({
    required this.index,
    required this.set,
    required this.isLast,
  });

  final int index;
  final StrengthWarmupSet set;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        border: Border(
          bottom: isLast
              ? BorderSide.none
              : const BorderSide(color: IronColors.border),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 44,
            child: Text(
              '0$index',
              style: text.labelSmall?.copyWith(color: IronColors.accentBright),
            ),
          ),
          Expanded(child: Text('${set.reps} reps')),
          Text(
            '${_formatLoad(set.loadKg)} kg',
            style: text.titleMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _LogRow extends StatelessWidget {
  const _LogRow({required this.log, required this.isPersonalRecord});

  final StrengthSetLog log;
  final bool isPersonalRecord;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final lift = StrengthLift.fromId(log.liftId);
    return Container(
      constraints: const BoxConstraints(minHeight: 48),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: IronColors.border)),
      ),
      child: Row(
        children: [
          Expanded(child: Text(lift.label)),
          Text(
            '${_formatLoad(log.loadKg)} kg × ${log.reps}',
            style: text.titleMedium?.copyWith(
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (isPersonalRecord) ...[
            const SizedBox(width: IronSpacing.s),
            Text(
              'PR',
              style: text.labelSmall?.copyWith(color: IronColors.accentBright),
            ),
          ],
        ],
      ),
    );
  }
}

String _formatLoad(double load) =>
    load == load.roundToDouble() ? load.toStringAsFixed(0) : load.toString();
