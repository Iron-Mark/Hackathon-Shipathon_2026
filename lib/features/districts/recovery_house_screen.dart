import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../application/game_session.dart';
import '../../domain/campaign.dart';
import '../../domain/districts/recovery_house_rules.dart';
import '../shared/icons.dart';
import '../shared/widgets.dart';

class RecoveryHouseScreen extends StatefulWidget {
  const RecoveryHouseScreen({super.key});

  @override
  State<RecoveryHouseScreen> createState() => _RecoveryHouseScreenState();
}

class _RecoveryHouseScreenState extends State<RecoveryHouseScreen> {
  RecoveryHouseProgress _progress = RecoveryHouseProgress();
  int _sleepHours = 8;
  int _stress = 2;
  int _fatigue = 2;
  bool _breathingComplete = false;
  bool _hydrationComplete = false;
  bool _loaded = false;
  bool _savedToday = false;
  bool _saveUnavailable = false;
  String? _recordIssue;
  GameSession? _session;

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
    if (!mounted || _loaded || session == null) return;
    setState(() => _loadRecord(session));
  }

  void _loadRecord(GameSession session) {
    if (_loaded || session.phase == SessionPhase.loading) return;
    _loaded = true;
    final raw = session.readDistrictRecord(recoveryHouseRecordId);
    if (raw == null) return;
    try {
      _progress = RecoveryHouseProgress.fromJson(raw);
      final today = _progress.checkInFor(DateTime.now());
      if (today != null) {
        _sleepHours = today.sleepHours;
        _stress = today.stress;
        _fatigue = today.fatigue;
        _breathingComplete = today.breathingComplete;
        _hydrationComplete = today.hydrationComplete;
      }
    } on FormatException {
      _recordIssue =
          'Saved recovery data could not be read and has been left unchanged.';
    }
  }

  @override
  void dispose() {
    _session?.removeListener(_onSessionChanged);
    super.dispose();
  }

  bool _hasSaveTarget() {
    final session = GameScope.sessionOf(context);
    return session.isPlaying || session.hasExistingSave;
  }

  bool _canSave() {
    return !_saveUnavailable && _recordIssue == null && _hasSaveTarget();
  }

  void _save() {
    if (!_canSave()) return;
    final session = GameScope.sessionOf(context);
    final now = DateTime.now();
    final next = _progress.withCheckIn(
      RecoveryCheckIn(
        date: now,
        sleepHours: _sleepHours,
        stress: _stress,
        fatigue: _fatigue,
        breathingComplete: _breathingComplete,
        hydrationComplete: _hydrationComplete,
      ),
    );
    try {
      session.saveDistrictRecord(
        recoveryHouseRecordId,
        next.toJson(),
        campaignActivity: CampaignActivity.recoveryCheckIn,
      );
    } on StateError {
      setState(() {
        _saveUnavailable = true;
        _savedToday = false;
      });
      return;
    }
    setState(() {
      _progress = next;
      _recordIssue = null;
      _savedToday = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final draft = RecoveryCheckIn(
      date: today,
      sleepHours: _sleepHours,
      stress: _stress,
      fatigue: _fatigue,
      breathingComplete: _breathingComplete,
      hydrationComplete: _hydrationComplete,
    );
    final suggestion = draft.trainingSuggestion;
    final canSave = _canSave();
    final text = Theme.of(context).textTheme;

    return IronScreen(
      title: 'Recovery House',
      subtitle: 'Check in, choose a small habit, and keep your progress.',
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_hasSaveTarget() || _saveUnavailable)
              Padding(
                padding: const EdgeInsets.only(bottom: IronSpacing.l),
                child: Semantics(
                  liveRegion: true,
                  child: IronPanel(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const IronIcon(
                          IronIconKind.locked,
                          color: IronColors.textMuted,
                        ),
                        const SizedBox(width: IronSpacing.m),
                        Expanded(
                          child: Text(
                            _saveUnavailable
                                ? 'No active or existing save is available. Start or continue a game before saving.'
                                : 'Start or continue a game to save recovery progress.',
                            style: text.bodyMedium,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (_recordIssue != null)
              Padding(
                padding: const EdgeInsets.only(bottom: IronSpacing.l),
                child: Text(
                  _recordIssue!,
                  style: text.bodyMedium?.copyWith(color: IronColors.fatigue),
                ),
              ),
            IronPanel(
              accent: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionLabel('Today’s check-in'),
                  const SizedBox(height: IronSpacing.s),
                  _CheckInSlider(
                    label: 'SLEEP',
                    value: _sleepHours,
                    min: 0,
                    max: 12,
                    valueLabel: '$_sleepHours hours',
                    lowLabel: '0 hours',
                    highLabel: '12 hours',
                    onChanged: (value) => setState(() {
                      _sleepHours = value;
                      _savedToday = false;
                    }),
                  ),
                  const Divider(height: IronSpacing.xl),
                  _CheckInSlider(
                    label: 'STRESS',
                    value: _stress,
                    min: 1,
                    max: 5,
                    valueLabel: '$_stress of 5',
                    lowLabel: 'LOW',
                    highLabel: 'HIGH',
                    onChanged: (value) => setState(() {
                      _stress = value;
                      _savedToday = false;
                    }),
                  ),
                  const Divider(height: IronSpacing.xl),
                  _CheckInSlider(
                    label: 'FATIGUE',
                    value: _fatigue,
                    min: 1,
                    max: 5,
                    valueLabel: '$_fatigue of 5',
                    lowLabel: 'LOW',
                    highLabel: 'HIGH',
                    onChanged: (value) => setState(() {
                      _fatigue = value;
                      _savedToday = false;
                    }),
                  ),
                  const SizedBox(height: IronSpacing.l),
                  _Suggestion(suggestion: suggestion),
                  const SizedBox(height: IronSpacing.l),
                  const SectionLabel('Small recovery habits'),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _breathingComplete,
                    title: const Text('Take two minutes for slow breaths'),
                    subtitle: const Text('Mark complete when you finish.'),
                    onChanged: (value) => setState(() {
                      _breathingComplete = value ?? false;
                      _savedToday = false;
                    }),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: _hydrationComplete,
                    title: const Text('Take a water break'),
                    subtitle: const Text('A simple pause to drink water.'),
                    onChanged: (value) => setState(() {
                      _hydrationComplete = value ?? false;
                      _savedToday = false;
                    }),
                  ),
                  const SizedBox(height: IronSpacing.m),
                  FilledButton.icon(
                    onPressed: canSave ? _save : null,
                    icon: const ExcludeSemantics(
                      child: IronIcon(IronIconKind.save),
                    ),
                    label: const Text('SAVE TODAY’S CHECK-IN'),
                  ),
                  if (_savedToday) ...[
                    const SizedBox(height: IronSpacing.s),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        'Today’s recovery check-in is saved.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: IronSpacing.l),
            IronPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionLabel('Progress record'),
                  const SizedBox(height: IronSpacing.m),
                  Row(
                    children: [
                      Expanded(
                        child: _ProgressValue(
                          label: 'CHECK-INS',
                          value: '${_progress.checkIns.length}',
                        ),
                      ),
                      Expanded(
                        child: _ProgressValue(
                          label: 'CURRENT STREAK',
                          value: '${_progress.currentStreak(today)} days',
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: IronSpacing.xl),
                  if (_progress.checkIns.isEmpty)
                    Text(
                      'Your first saved check-in will start the record.',
                      style: text.bodyMedium?.copyWith(
                        color: IronColors.textMuted,
                      ),
                    )
                  else
                    for (final entry in _progress.checkIns.reversed.take(3))
                      Padding(
                        padding: const EdgeInsets.only(bottom: IronSpacing.s),
                        child: Text(
                          '${_dateLabel(entry.date)}  ·  '
                          'Sleep ${entry.sleepHours}h  ·  '
                          'Stress ${entry.stress}/5  ·  Fatigue ${entry.fatigue}/5',
                          style: text.bodyMedium,
                        ),
                      ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CheckInSlider extends StatelessWidget {
  const _CheckInSlider({
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.valueLabel,
    required this.lowLabel,
    required this.highLabel,
    required this.onChanged,
  });

  final String label;
  final int value, min, max;
  final String valueLabel, lowLabel, highLabel;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(child: SectionLabel(label)),
            Text(valueLabel, style: text.titleMedium),
          ],
        ),
        Slider(
          value: value.toDouble(),
          min: min.toDouble(),
          max: max.toDouble(),
          divisions: max - min,
          label: valueLabel,
          semanticFormatterCallback: (next) => label == 'SLEEP'
              ? '${next.round()} hours'
              : '$label ${next.round()} of $max',
          onChanged: (next) => onChanged(next.round()),
        ),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(lowLabel, style: text.labelSmall),
            Text(highLabel, style: text.labelSmall),
          ],
        ),
      ],
    );
  }
}

class _Suggestion extends StatelessWidget {
  const _Suggestion({required this.suggestion});

  final RecoveryTrainingSuggestion suggestion;

  @override
  Widget build(BuildContext context) {
    final considerDeload =
        suggestion == RecoveryTrainingSuggestion.considerDeload;
    return Semantics(
      label: 'Training note',
      child: Container(
        padding: const EdgeInsets.all(IronSpacing.m),
        decoration: BoxDecoration(
          color: IronColors.surfaceRaised,
          border: Border(
            left: BorderSide(
              color: considerDeload ? IronColors.fatigue : IronColors.recovery,
              width: 3,
            ),
          ),
        ),
        child: Text(
          considerDeload
              ? 'Consider a deload or lighter training session today.'
              : 'No deload suggestion from this check-in.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
      ),
    );
  }
}

class _ProgressValue extends StatelessWidget {
  const _ProgressValue({required this.label, required this.value});

  final String label, value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionLabel(label),
      const SizedBox(height: IronSpacing.xs),
      Text(value, style: Theme.of(context).textTheme.titleLarge),
    ],
  );
}

String _dateLabel(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-'
    '${date.month.toString().padLeft(2, '0')}-'
    '${date.day.toString().padLeft(2, '0')}';
