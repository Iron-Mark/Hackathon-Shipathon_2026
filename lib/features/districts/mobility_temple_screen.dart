import 'dart:async';

import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../application/game_session.dart';
import '../../domain/campaign.dart';
import '../../domain/districts/mobility_temple_rules.dart';
import '../shared/widgets.dart';

class MobilityTempleScreen extends StatefulWidget {
  const MobilityTempleScreen({super.key});

  @override
  State<MobilityTempleScreen> createState() => _MobilityTempleScreenState();
}

enum _Stage {
  readiness,
  range,
  rangeQuality,
  balance,
  balanceQuality,
  paused,
  complete,
  unavailable,
}

class _MobilityTempleScreenState extends State<MobilityTempleScreen> {
  static const _recordId = 'mobility_temple';
  static const _holdSeconds = 8;

  _Stage _stage = _Stage.readiness;
  MobilityQuality? _rangeQuality;
  MobilityTempleRecord _record = MobilityTempleRecord.empty;
  GameSession? _session;
  bool _sessionReady = false;
  GameSession? _recordSession;
  String? _loadedRecordJson;
  Timer? _balanceTimer;
  int _rangeReps = 0;
  int _secondsRemaining = _holdSeconds;
  String? _recordError;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final session = GameScope.sessionOf(context);
    if (!identical(_session, session)) {
      _session?.removeListener(_onSessionChanged);
      _session = session;
      _sessionReady = false;
      session.addListener(_onSessionChanged);
    }
    _loadRecordWhenReady(session);
  }

  void _onSessionChanged() {
    final session = _session;
    if (!mounted || _sessionReady || session == null) return;
    setState(() => _loadRecordWhenReady(session));
  }

  void _loadRecordWhenReady(GameSession session) {
    if (_sessionReady || session.phase == SessionPhase.loading) return;
    _sessionReady = true;
    _loadRecord(session);
  }

  bool _hasSave(GameSession session) =>
      session.isPlaying || session.hasExistingSave;

  void _loadRecord(GameSession session) {
    final saved = session.readDistrictRecord(_recordId);
    if (identical(session, _recordSession) && saved == _loadedRecordJson) {
      return;
    }
    _recordSession = session;
    _loadedRecordJson = saved;
    try {
      _record = saved == null
          ? MobilityTempleRecord.empty
          : MobilityTempleRecord.fromJson(saved);
      _recordError = null;
    } on FormatException {
      _recordError = 'Saved challenge progress uses an unsupported format.';
    }
  }

  @override
  void dispose() {
    _session?.removeListener(_onSessionChanged);
    _balanceTimer?.cancel();
    super.dispose();
  }

  void _choosePace(MobilityPace pace) {
    if (!MobilityTempleRules.canContinue(pace)) {
      setState(() {
        _stage = _Stage.paused;
      });
      return;
    }
    setState(() {
      _rangeReps = 0;
      _stage = _Stage.range;
    });
  }

  void _markRangeRep() {
    setState(() {
      _rangeReps += 1;
      if (_rangeReps >= 3) _stage = _Stage.rangeQuality;
    });
  }

  void _startBalance() {
    if (_balanceTimer != null) return;
    setState(() => _secondsRemaining = _holdSeconds);
    _balanceTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() {
        _secondsRemaining -= 1;
        if (_secondsRemaining <= 0) {
          timer.cancel();
          _balanceTimer = null;
          _stage = _Stage.balanceQuality;
        }
      });
    });
  }

  void _finishBalanceEarly() {
    _balanceTimer?.cancel();
    _balanceTimer = null;
    setState(() => _stage = _Stage.balanceQuality);
  }

  void _finishChallenge(MobilityQuality quality) {
    final session = GameScope.sessionOf(context);
    if (!session.isPlaying && !session.hasExistingSave) {
      setState(() => _stage = _Stage.unavailable);
      return;
    }

    final score = MobilityTempleRules.score(
      range: _rangeQuality!,
      balance: quality,
    );
    final updated = _record.recordRun(
      score,
      DateTime.now().toUtc().toIso8601String(),
    );
    try {
      session.saveDistrictRecord(
        _recordId,
        updated.toJson(),
        campaignActivity: CampaignActivity.mobilityChallenge,
      );
      setState(() {
        _record = updated;
        _stage = _Stage.complete;
      });
    } on StateError {
      setState(() => _stage = _Stage.unavailable);
    }
  }

  void _restart() {
    _balanceTimer?.cancel();
    _balanceTimer = null;
    setState(() {
      _stage = _Stage.readiness;
      _rangeQuality = null;
      _rangeReps = 0;
      _secondsRemaining = _holdSeconds;
    });
  }

  @override
  Widget build(BuildContext context) {
    final session = GameScope.sessionOf(context);
    return ListenableBuilder(
      listenable: session,
      builder: (context, _) {
        if (!_hasSave(session)) {
          return const IronScreen(
            title: 'Mobility Temple',
            subtitle: 'A controlled movement-quality challenge',
            child: _SaveRequired(),
          );
        }
        _loadRecord(session);
        if (_recordError != null) {
          return IronScreen(
            title: 'Mobility Temple',
            subtitle: 'A controlled movement-quality challenge',
            child: _RecordUnavailable(message: _recordError!),
          );
        }
        return IronScreen(
          title: 'Mobility Temple',
          subtitle: 'Move with control. Choose your own comfortable range.',
          child: ListView(
            children: [
              _StageProgress(stage: _stage),
              const SizedBox(height: IronSpacing.l),
              _stageContent(context),
              const SizedBox(height: IronSpacing.l),
              _ProgressSummary(record: _record),
            ],
          ),
        );
      },
    );
  }

  Widget _stageContent(BuildContext context) {
    final text = Theme.of(context).textTheme;
    switch (_stage) {
      case _Stage.readiness:
        return IronPanel(
          padding: const EdgeInsets.all(IronSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionLabel('Readiness check'),
              const SizedBox(height: IronSpacing.s),
              Text('How would you like to move today?', style: text.titleLarge),
              const SizedBox(height: IronSpacing.s),
              Text(
                'This is a self-check, not an assessment. Choose a comfortable '
                'pace; you can stop at any point.',
                style: text.bodyMedium?.copyWith(color: IronColors.textMuted),
              ),
              const SizedBox(height: IronSpacing.l),
              _ChoiceButton(
                label: 'STEADY PACE',
                detail: 'Continue at a comfortable pace',
                onPressed: () => _choosePace(MobilityPace.steady),
              ),
              const SizedBox(height: IronSpacing.s),
              _ChoiceButton(
                label: 'GENTLE PACE',
                detail: 'Use smaller ranges or extra support',
                onPressed: () => _choosePace(MobilityPace.gentle),
              ),
              const SizedBox(height: IronSpacing.s),
              OutlinedButton(
                onPressed: () => _choosePace(MobilityPace.pause),
                child: const Text('PAUSE FOR TODAY'),
              ),
            ],
          ),
        );
      case _Stage.range:
        return IronPanel(
          padding: const EdgeInsets.all(IronSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionLabel('01 · Controlled range'),
              const SizedBox(height: IronSpacing.s),
              Text('Slow reach', style: text.titleLarge),
              const SizedBox(height: IronSpacing.s),
              Text(
                'Reach through a comfortable range, then return smoothly. '
                'Seated or standing is fine. Mark three deliberate '
                'repetitions; the game does not track your movement.',
                style: text.bodyMedium?.copyWith(color: IronColors.textMuted),
              ),
              const SizedBox(height: IronSpacing.xl),
              Semantics(
                label: 'Controlled reaches, $_rangeReps of 3',
                child: LinearProgressIndicator(
                  value: _rangeReps / 3,
                  minHeight: 8,
                  backgroundColor: IronColors.surfaceRaised,
                  color: IronColors.accentBright,
                ),
              ),
              const SizedBox(height: IronSpacing.s),
              Text('$_rangeReps / 3', textAlign: TextAlign.center),
              const SizedBox(height: IronSpacing.l),
              FilledButton(
                onPressed: _markRangeRep,
                child: Text('MARK REP ${_rangeReps + 1}'),
              ),
            ],
          ),
        );
      case _Stage.rangeQuality:
        return _qualityPanel(
          title: 'Controlled range',
          prompt: 'How did that range feel to control?',
          onChoose: (quality) => setState(() {
            _rangeQuality = quality;
            _stage = _Stage.balance;
          }),
        );
      case _Stage.balance:
        final running = _balanceTimer != null;
        return IronPanel(
          padding: const EdgeInsets.all(IronSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SectionLabel('02 · Balance'),
              const SizedBox(height: IronSpacing.s),
              Text('Find a steady position', style: text.titleLarge),
              const SizedBox(height: IronSpacing.s),
              Text(
                'Stand or sit comfortably. Keep nearby support if you want. '
                'This timer is a practice cue, not a balance measurement.',
                style: text.bodyMedium?.copyWith(color: IronColors.textMuted),
              ),
              const SizedBox(height: IronSpacing.xl),
              Semantics(
                liveRegion: true,
                label: running
                    ? 'Balance practice, $_secondsRemaining seconds remaining'
                    : 'Balance practice timer, $_holdSeconds seconds',
                child: Text(
                  running ? '$_secondsRemaining' : '$_holdSeconds',
                  textAlign: TextAlign.center,
                  style: text.displayLarge?.copyWith(
                    color: IronColors.accentBright,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ),
              const SizedBox(height: IronSpacing.l),
              if (!running)
                FilledButton(
                  onPressed: _startBalance,
                  child: const Text('START PRACTICE'),
                )
              else
                OutlinedButton(
                  onPressed: _finishBalanceEarly,
                  child: const Text('END & RATE CONTROL'),
                ),
            ],
          ),
        );
      case _Stage.balanceQuality:
        return _qualityPanel(
          title: 'Balance',
          prompt: 'How steady and controlled did it feel?',
          onChoose: _finishChallenge,
        );
      case _Stage.paused:
        return IronPanel(
          padding: const EdgeInsets.all(IronSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionLabel('Challenge paused'),
              const SizedBox(height: IronSpacing.s),
              Text('No need to push today.', style: text.titleLarge),
              const SizedBox(height: IronSpacing.s),
              Text(
                'Nothing was recorded. Return whenever you want to try again.',
                style: text.bodyMedium?.copyWith(color: IronColors.textMuted),
              ),
              const SizedBox(height: IronSpacing.l),
              OutlinedButton(
                onPressed: _restart,
                child: const Text('BACK TO CHECK-IN'),
              ),
            ],
          ),
        );
      case _Stage.complete:
        return _ResultPanel(record: _record, onAgain: _restart);
      case _Stage.unavailable:
        return _RecordUnavailable(
          message:
              'A saved game is required to record this challenge. '
              'Start or continue a game, then try again.',
          onBack: _restart,
        );
    }
  }

  Widget _qualityPanel({
    required String title,
    required String prompt,
    required ValueChanged<MobilityQuality> onChoose,
  }) => IronPanel(
    padding: const EdgeInsets.all(IronSpacing.xl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionLabel(title),
        const SizedBox(height: IronSpacing.s),
        Text(prompt, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: IronSpacing.l),
        _ChoiceButton(
          label: 'CONTROLLED',
          detail: 'Smooth and steady in my chosen range',
          onPressed: () => onChoose(MobilityQuality.controlled),
        ),
        const SizedBox(height: IronSpacing.s),
        _ChoiceButton(
          label: 'ADJUSTED',
          detail: 'I used a smaller range or extra support',
          onPressed: () => onChoose(MobilityQuality.adjusted),
        ),
        const SizedBox(height: IronSpacing.s),
        OutlinedButton(
          onPressed: () => onChoose(MobilityQuality.stopped),
          child: const Text('PAUSED OR SKIPPED'),
        ),
      ],
    ),
  );
}

class _ChoiceButton extends StatelessWidget {
  const _ChoiceButton({
    required this.label,
    required this.detail,
    required this.onPressed,
  });

  final String label;
  final String detail;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => OutlinedButton(
    onPressed: onPressed,
    style: OutlinedButton.styleFrom(
      minimumSize: const Size.fromHeight(56),
      padding: const EdgeInsets.symmetric(
        horizontal: IronSpacing.l,
        vertical: IronSpacing.s,
      ),
      alignment: Alignment.centerLeft,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(label),
        Text(
          detail,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: IronColors.textMuted),
        ),
      ],
    ),
  );
}

class _StageProgress extends StatelessWidget {
  const _StageProgress({required this.stage});
  final _Stage stage;

  @override
  Widget build(BuildContext context) {
    final active = switch (stage) {
      _Stage.readiness || _Stage.paused || _Stage.unavailable => 0,
      _Stage.range || _Stage.rangeQuality => 1,
      _Stage.balance || _Stage.balanceQuality => 2,
      _Stage.complete => 2,
    };
    final labels = ['CHECK-IN', 'RANGE', 'BALANCE'];
    return Semantics(
      label:
          'Challenge step ${stage == _Stage.complete ? 3 : active + 1} of 3: '
          '${labels[active]}',
      child: Row(
        children: [
          for (var index = 0; index < labels.length; index++) ...[
            if (index > 0) const SizedBox(width: IronSpacing.s),
            Expanded(
              child: Container(
                height: 4,
                decoration: BoxDecoration(
                  color: index <= active
                      ? IronColors.accentBright
                      : IronColors.surfaceRaised,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ProgressSummary extends StatelessWidget {
  const _ProgressSummary({required this.record});
  final MobilityTempleRecord record;

  @override
  Widget build(BuildContext context) {
    if (record.completedRuns == 0) {
      return const Text(
        'No completed runs yet',
        textAlign: TextAlign.center,
        style: TextStyle(color: IronColors.textMuted),
      );
    }
    return Text(
      'BEST ${record.bestScore}  |  AVG ${record.averageScore}  |  '
      '${record.completedRuns} RUNS',
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: IronColors.textMuted,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class _ResultPanel extends StatelessWidget {
  const _ResultPanel({required this.record, required this.onAgain});
  final MobilityTempleRecord record;
  final VoidCallback onAgain;

  @override
  Widget build(BuildContext context) => IronPanel(
    accent: true,
    padding: const EdgeInsets.all(IronSpacing.xl),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionLabel('Run recorded', color: IronColors.success),
        const SizedBox(height: IronSpacing.s),
        Text(
          '${record.lastScore}',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.displayLarge?.copyWith(
            color: IronColors.accentBright,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
        const Text('MOVEMENT QUALITY SCORE', textAlign: TextAlign.center),
        const SizedBox(height: IronSpacing.l),
        Text(
          'Best ${record.bestScore}  |  Average ${record.averageScore}  |  '
          '${record.completedRuns} completed',
        ),
        const SizedBox(height: IronSpacing.l),
        FilledButton(onPressed: onAgain, child: const Text('RUN IT AGAIN')),
      ],
    ),
  );
}

class _SaveRequired extends StatelessWidget {
  const _SaveRequired();

  @override
  Widget build(BuildContext context) => Center(
    child: IronPanel(
      accent: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Progress unavailable'),
          const SizedBox(height: IronSpacing.s),
          Text(
            'Start or continue a game to save Mobility Temple progress.',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: IronSpacing.s),
          const Text(
            'Your challenge record is stored with your game save.',
            style: TextStyle(color: IronColors.textMuted),
          ),
        ],
      ),
    ),
  );
}

class _RecordUnavailable extends StatelessWidget {
  const _RecordUnavailable({required this.message, this.onBack});
  final String message;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Center(
    child: IronPanel(
      accent: true,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionLabel('Progress unavailable', color: IronColors.fatigue),
          const SizedBox(height: IronSpacing.s),
          Text(message, style: Theme.of(context).textTheme.bodyLarge),
          if (onBack != null) ...[
            const SizedBox(height: IronSpacing.l),
            OutlinedButton(
              onPressed: onBack,
              child: const Text('BACK TO CHECK-IN'),
            ),
          ],
        ],
      ),
    ),
  );
}
