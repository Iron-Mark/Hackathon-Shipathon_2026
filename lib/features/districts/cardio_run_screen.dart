import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../application/game_session.dart';
import '../../domain/campaign.dart';
import '../../domain/districts/cardio_run_rules.dart';
import '../shared/icons.dart';
import '../shared/widgets.dart';

const cardioRunRecordId = 'cardio_run';

class CardioRunScreen extends StatefulWidget {
  const CardioRunScreen({super.key});

  @override
  State<CardioRunScreen> createState() => _CardioRunScreenState();
}

class _CardioRunScreenState extends State<CardioRunScreen> {
  CardioRunProgress? _run;
  CardioRunRecord _record = const CardioRunRecord();
  Timer? _timer;
  GameSession? _session;
  bool _loaded = false;
  bool _paused = false;
  bool _savedRun = false;
  bool _saveUnavailable = false;
  String? _recordIssue;
  String? _saveMessage;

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
    if (!_hasSave(session)) return;
    try {
      _record = CardioRunRecord.fromJson(
        session.readDistrictRecord(cardioRunRecordId),
      );
    } on FormatException {
      _recordIssue = 'Saved Cardio Run data could not be read.';
    }
  }

  @override
  void dispose() {
    _session?.removeListener(_onSessionChanged);
    _timer?.cancel();
    super.dispose();
  }

  bool _hasSave(GameSession session) =>
      session.isPlaying || session.hasExistingSave;

  bool _canStart(GameSession session) => !_saveUnavailable && _hasSave(session);

  void _start() {
    final session = GameScope.sessionOf(context);
    if (!_canStart(session)) return;
    _timer?.cancel();
    setState(() {
      _run = CardioRunProgress.start();
      _paused = false;
      _savedRun = false;
      _saveMessage = null;
    });
    _scheduleTick();
  }

  void _scheduleTick() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _run == null || _paused || _run!.isComplete) return;
      final next = _run!.tick();
      setState(() => _run = next);
      if (next.isComplete) {
        _timer?.cancel();
        _saveCompletedRun(next);
      }
    });
  }

  void _togglePause() {
    if (_run == null || _run!.isComplete) return;
    if (_paused) {
      setState(() => _paused = false);
      _scheduleTick();
    } else {
      _timer?.cancel();
      setState(() => _paused = true);
    }
  }

  void _saveCompletedRun(CardioRunProgress run) {
    final session = GameScope.sessionOf(context);
    if (!_hasSave(session) || _saveUnavailable) {
      setState(() {
        _saveUnavailable = true;
        _saveMessage =
            'Run complete, but there is no active or existing game save. '
            'This score was not recorded.';
      });
      return;
    }
    if (_recordIssue != null) {
      setState(() {
        _saveMessage =
            'Run complete. The unreadable saved record was kept unchanged.';
      });
      return;
    }

    final next = _record.completedRun(
      score: run.score,
      durationSeconds: run.elapsedSeconds,
    );
    try {
      session.saveDistrictRecord(
        cardioRunRecordId,
        next.toJson(),
        campaignActivity: CampaignActivity.cardioRun,
      );
    } on StateError {
      setState(() {
        _saveUnavailable = true;
        _saveMessage =
            'Run complete, but the game save is no longer available. '
            'This score was not recorded.';
      });
      return;
    }
    setState(() {
      _record = next;
      _savedRun = true;
      _saveMessage = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = GameScope.sessionOf(context);
    final text = Theme.of(context).textTheme;
    final run = _run;
    final interval = run?.currentInterval;
    final round = interval == null
        ? 3
        : CardioRunRules.intervals
              .take(run!.intervalIndex + 1)
              .where((item) => item.isWork)
              .length;

    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        final hasSave = _hasSave(session);
        final canStartNow = _canStart(session);
        return IronScreen(
          title: 'Cardio Run',
          subtitle: 'Build endurance through controlled pace changes.',
          child: ListView(
            children: [
              if (!hasSave)
                Padding(
                  padding: const EdgeInsets.only(bottom: IronSpacing.l),
                  child: _Notice(
                    title: 'SAVE REQUIRED',
                    message:
                        'Start or continue a game before running. '
                        'Your Cardio Run record is stored with that save.',
                    color: IronColors.fatigue,
                  ),
                ),
              if (_recordIssue != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: IronSpacing.l),
                  child: _Notice(
                    title: 'RECORD UNAVAILABLE',
                    message:
                        '$_recordIssue A new run can be played, but this '
                        'record will not be overwritten.',
                    color: IronColors.fatigue,
                  ),
                ),
              if (_saveMessage != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: IronSpacing.l),
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _saveMessage!,
                      style: text.bodyMedium?.copyWith(
                        color: IronColors.fatigue,
                      ),
                    ),
                  ),
                ),
              IronPanel(
                accent: true,
                padding: const EdgeInsets.all(IronSpacing.xl),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SectionLabel(
                      run == null
                          ? 'INTERVAL SESSION · 57 SECONDS'
                          : run.isComplete
                          ? 'SESSION COMPLETE'
                          : interval!.isWork
                          ? 'WORK · ROUND $round OF 3'
                          : 'RECOVERY · ROUND $round OF 3',
                      color: interval?.isWork == true
                          ? IronColors.accentBright
                          : null,
                    ),
                    const SizedBox(height: IronSpacing.m),
                    Text(
                      run == null
                          ? 'Set your pace'
                          : run.isComplete
                          ? '${run.score}'
                          : '${run.secondsRemaining}',
                      textAlign: run?.isComplete == true
                          ? TextAlign.left
                          : TextAlign.center,
                      style: run?.isComplete == true
                          ? text.displaySmall?.copyWith(
                              color: IronColors.accentBright,
                              fontWeight: FontWeight.w900,
                            )
                          : text.displayMedium?.copyWith(
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                    ),
                    if (run?.isComplete == true)
                      Text(
                        'PACE SCORE / 100',
                        style: text.labelSmall?.copyWith(
                          color: IronColors.textMuted,
                        ),
                      )
                    else if (run != null)
                      Text(
                        'SECONDS LEFT',
                        textAlign: TextAlign.center,
                        style: text.labelSmall,
                      ),
                    const SizedBox(height: IronSpacing.l),
                    if (run == null) ...[
                      Text(
                        'Three work intervals move from steady to strong, '
                        'with short recovery windows between them. Match each '
                        'target zone to build your pacing score.',
                        style: text.bodyMedium,
                      ),
                      const SizedBox(height: IronSpacing.xl),
                      FilledButton.icon(
                        onPressed: canStartNow ? _start : null,
                        icon: const ExcludeSemantics(
                          child: IronIcon(IronIconKind.assetCardio),
                        ),
                        label: const Text('START RUN'),
                      ),
                    ] else if (run.isComplete) ...[
                      Text(
                        '${run.matchedWorkSeconds} of '
                        '${CardioRunRules.totalWorkSeconds} work seconds '
                        'matched the target pace.',
                        style: text.bodyMedium,
                      ),
                      const SizedBox(height: IronSpacing.l),
                      Text(
                        _scoreMessage(run.score),
                        style: text.bodyMedium?.copyWith(
                          color: IronColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: IronSpacing.xl),
                      FilledButton.icon(
                        onPressed: canStartNow ? _start : null,
                        icon: const ExcludeSemantics(
                          child: IronIcon(IronIconKind.rotateLeft),
                        ),
                        label: const Text('RUN AGAIN'),
                      ),
                    ] else ...[
                      Semantics(
                        label:
                            '${run.elapsedSeconds} of '
                            '${CardioRunRules.totalDurationSeconds} seconds',
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(3),
                          child: LinearProgressIndicator(
                            value:
                                run.elapsedSeconds /
                                CardioRunRules.totalDurationSeconds,
                            minHeight: 8,
                            backgroundColor: IronColors.surfaceRaised,
                            color: IronColors.accentBright,
                          ),
                        ),
                      ),
                      const SizedBox(height: IronSpacing.l),
                      if (interval!.isWork) ...[
                        Text(
                          'TARGET · ${interval.targetZone.label}',
                          textAlign: TextAlign.center,
                          style: text.titleMedium?.copyWith(
                            color: IronColors.accentBright,
                          ),
                        ),
                        const SizedBox(height: IronSpacing.xs),
                        Text(
                          'Choose the pace you are holding.',
                          textAlign: TextAlign.center,
                          style: text.bodySmall?.copyWith(
                            color: IronColors.textMuted,
                          ),
                        ),
                        const SizedBox(height: IronSpacing.m),
                        Wrap(
                          alignment: WrapAlignment.center,
                          spacing: IronSpacing.s,
                          runSpacing: IronSpacing.s,
                          children: [
                            for (final zone in CardioPaceZone.values)
                              Semantics(
                                button: true,
                                selected: run.selectedZone == zone,
                                label:
                                    '${zone.label} pace, ${zone.description}',
                                child: run.selectedZone == zone
                                    ? FilledButton(
                                        onPressed: () => setState(
                                          () => _run = run.selectPace(zone),
                                        ),
                                        child: Text(zone.label),
                                      )
                                    : OutlinedButton(
                                        onPressed: () => setState(
                                          () => _run = run.selectPace(zone),
                                        ),
                                        child: Text(zone.label),
                                      ),
                              ),
                          ],
                        ),
                      ] else ...[
                        Text(
                          'EASY RESET',
                          textAlign: TextAlign.center,
                          style: text.titleMedium?.copyWith(
                            color: IronColors.recovery,
                          ),
                        ),
                        const SizedBox(height: IronSpacing.xs),
                        Text(
                          'Ease off during this short recovery window.',
                          textAlign: TextAlign.center,
                          style: text.bodySmall?.copyWith(
                            color: IronColors.textMuted,
                          ),
                        ),
                      ],
                      const SizedBox(height: IronSpacing.l),
                      OutlinedButton.icon(
                        onPressed: _togglePause,
                        icon: ExcludeSemantics(
                          child: IronIcon(
                            _paused ? IronIconKind.play : IronIconKind.pause,
                          ),
                        ),
                        label: Text(_paused ? 'RESUME' : 'PAUSE'),
                      ),
                      if (_paused) ...[
                        const SizedBox(height: IronSpacing.s),
                        Text(
                          'RUN PAUSED',
                          textAlign: TextAlign.center,
                          style: text.labelSmall?.copyWith(
                            color: IronColors.fatigue,
                          ),
                        ),
                      ],
                    ],
                    if (run?.isComplete == true) ...[
                      const SizedBox(height: IronSpacing.l),
                      Text(
                        _savedRun
                            ? 'Run recorded in this game save.'
                            : _recordIssue == null
                            ? 'This run was not added to your saved record.'
                            : 'Saved record kept unchanged.',
                        style: text.bodySmall?.copyWith(
                          color: _savedRun
                              ? IronColors.success
                              : IronColors.fatigue,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: IronSpacing.l),
              _PaceGuide(text: text),
              const SizedBox(height: IronSpacing.l),
              _RecordPanel(record: _record),
              if (!canStartNow && hasSave && _saveUnavailable) ...[
                const SizedBox(height: IronSpacing.s),
                Text(
                  'A game save is no longer available. Start or continue a '
                  'game before saving another run.',
                  style: text.bodySmall?.copyWith(color: IronColors.fatigue),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  String _scoreMessage(int score) {
    if (score >= 85) return 'Consistent pacing across the intervals.';
    if (score >= 60) return 'A controlled start. Keep building consistency.';
    return 'Use the target labels to guide your next run.';
  }
}

class _Notice extends StatelessWidget {
  const _Notice({
    required this.title,
    required this.message,
    required this.color,
  });

  final String title;
  final String message;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      liveRegion: true,
      child: IronPanel(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: IronIcon(IronIconKind.info, color: color, size: 20),
            ),
            const SizedBox(width: IronSpacing.m),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SectionLabel(title, color: color),
                  const SizedBox(height: IronSpacing.xs),
                  Text(message, style: Theme.of(context).textTheme.bodyMedium),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PaceGuide extends StatelessWidget {
  const _PaceGuide({required this.text});

  final TextTheme text;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Pace zones'),
        const SizedBox(height: IronSpacing.s),
        for (final zone in CardioPaceZone.values)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: IronSpacing.xs),
            child: Row(
              children: [
                SizedBox(
                  width: 84,
                  child: Text(
                    zone.label,
                    style: text.labelSmall?.copyWith(color: IronColors.text),
                  ),
                ),
                Expanded(
                  child: Text(
                    zone.description,
                    style: text.bodySmall?.copyWith(
                      color: IronColors.textMuted,
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _RecordPanel extends StatelessWidget {
  const _RecordPanel({required this.record});

  final CardioRunRecord record;

  @override
  Widget build(BuildContext context) {
    return IronPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionLabel('Run record'),
          const SizedBox(height: IronSpacing.m),
          Row(
            children: [
              Expanded(
                child: _RecordValue(
                  label: 'SESSIONS',
                  value: '${record.sessionsCompleted}',
                ),
              ),
              Expanded(
                child: _RecordValue(
                  label: 'BEST SCORE',
                  value: '${record.bestScore}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _RecordValue extends StatelessWidget {
  const _RecordValue({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      SectionLabel(label),
      const SizedBox(height: IronSpacing.xs),
      Text(
        value,
        style: Theme.of(context).textTheme.titleLarge?.copyWith(
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ],
  );
}
