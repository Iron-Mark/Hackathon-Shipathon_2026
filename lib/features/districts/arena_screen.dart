import 'package:flutter/material.dart';

import '../../app/app.dart';
import '../../app/theme.dart';
import '../../application/game_session.dart';
import '../../domain/campaign.dart';
import '../../domain/districts/arena_rules.dart';
import '../shared/icons.dart';
import '../shared/widgets.dart';

class ArenaScreen extends StatefulWidget {
  const ArenaScreen({super.key});

  @override
  State<ArenaScreen> createState() => _ArenaScreenState();
}

class _ArenaScreenState extends State<ArenaScreen> {
  static const _recordId = 'arena';

  final _resultController = TextEditingController();
  ArenaEvent _event = ArenaEvent.strength;
  ArenaRecord _record = ArenaRecord();
  bool _canSave = false;
  bool _loaded = false;
  GameSession? _session;
  String? _inputError;
  String? _recordError;
  String? _saveError;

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
    _canSave = session.isPlaying || session.hasExistingSave;
    final stored = session.readDistrictRecord(_recordId);
    if (stored == null) return;
    try {
      _record = ArenaRecord.fromJson(stored);
    } on FormatException {
      _recordError =
          'Saved Arena history is unreadable and will not be overwritten.';
    }
  }

  @override
  void dispose() {
    _session?.removeListener(_onSessionChanged);
    _resultController.dispose();
    super.dispose();
  }

  void _saveResult() {
    final value = double.tryParse(_resultController.text.trim());
    if (value == null || !value.isFinite || value <= 0) {
      setState(() => _inputError = 'Enter a result greater than zero.');
      return;
    }
    if (!_canSave) {
      setState(
        () => _saveError = 'Start or continue a game before saving Arena data.',
      );
      return;
    }
    if (_recordError != null) return;

    final attempt = ArenaRules.evaluate(_event, value);
    final next = _record.add(attempt);
    try {
      GameScope.sessionOf(context).saveDistrictRecord(
        _recordId,
        next.toJson(),
        campaignActivity: CampaignActivity.arenaResult,
      );
    } on StateError {
      setState(() {
        _canSave = false;
        _saveError = 'No active or existing save. Arena result was not saved.';
      });
      return;
    }
    setState(() {
      _record = next;
      _inputError = null;
      _saveError = null;
      _resultController.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final latest = _record.history.isEmpty ? null : _record.history.first;

    return IronScreen(
      title: 'Arena',
      subtitle: 'Offline events scored against fixed local benchmarks.',
      child: ListView(
        children: [
          if (!_canSave || _saveError != null)
            Padding(
              padding: const EdgeInsets.only(bottom: IronSpacing.l),
              child: IronPanel(
                accent: true,
                child: Text(
                  _saveError ??
                      'No game save is available. You can explore benchmarks, '
                          'but results cannot be saved until you start or '
                          'continue a game.',
                  style: text.bodyMedium,
                ),
              ),
            ),
          IronPanel(
            accent: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SectionLabel('Choose event'),
                const SizedBox(height: IronSpacing.s),
                DropdownButtonFormField<ArenaEvent>(
                  initialValue: _event,
                  decoration: const InputDecoration(labelText: 'Event'),
                  icon: const ExcludeSemantics(
                    child: IronIcon(IronIconKind.chevronDown),
                  ),
                  items: [
                    for (final event in ArenaEvent.values)
                      DropdownMenuItem(value: event, child: Text(event.label)),
                  ],
                  onChanged: (event) {
                    if (event != null) {
                      setState(() {
                        _event = event;
                        _inputError = null;
                        _resultController.clear();
                      });
                    }
                  },
                ),
                const SizedBox(height: IronSpacing.m),
                Text(
                  _event.guidance,
                  style: text.bodySmall?.copyWith(color: IronColors.textMuted),
                ),
                const SizedBox(height: IronSpacing.l),
                TextField(
                  controller: _resultController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: InputDecoration(
                    labelText: _event.inputLabel,
                    errorText: _inputError,
                  ),
                  onChanged: (_) {
                    if (_inputError != null) {
                      setState(() => _inputError = null);
                    }
                  },
                ),
                const SizedBox(height: IronSpacing.l),
                FilledButton(
                  onPressed: _canSave && _recordError == null
                      ? _saveResult
                      : null,
                  child: const Text('RECORD LOCAL RESULT'),
                ),
                if (_recordError != null || _saveError != null) ...[
                  const SizedBox(height: IronSpacing.s),
                  Text(
                    _recordError ?? _saveError!,
                    style: text.bodySmall?.copyWith(color: IronColors.fatigue),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: IronSpacing.l),
          if (latest != null) ...[
            IronPanel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionLabel('Latest result'),
                  const SizedBox(height: IronSpacing.s),
                  Text(
                    '${latest.score} / 1000',
                    style: text.headlineSmall?.copyWith(
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  Text(
                    '${latest.event.label} · ${_formatResult(latest)} · '
                    'Rank ${latest.rank}/4 — ${latest.tier}',
                    style: text.bodyMedium,
                  ),
                ],
              ),
            ),
            const SizedBox(height: IronSpacing.l),
          ],
          _benchmarks(text),
          const SizedBox(height: IronSpacing.l),
          _personalBest(text),
          const SizedBox(height: IronSpacing.l),
          _history(text),
          const SizedBox(height: IronSpacing.l),
          Text(
            'Results and ranks are local to this save. There is no online '
            'matchmaking or public leaderboard.',
            style: text.bodySmall?.copyWith(color: IronColors.textMuted),
          ),
        ],
      ),
    );
  }

  Widget _benchmarks(TextTheme text) => IronPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Fixed benchmark tiers'),
        const SizedBox(height: IronSpacing.s),
        Text(
          '${_event.metric}: '
          '${_event.lowerIsBetter ? 'at or under' : 'at or over'} the listed '
          'mark. Score is linear from 0 to 1000 and capped there; strength and '
          'hybrid scale from zero, while endurance uses 40 minutes as zero. '
          'Rank is the highest benchmark reached.',
          style: text.bodySmall?.copyWith(color: IronColors.textMuted),
        ),
        const SizedBox(height: IronSpacing.m),
        for (var index = 0; index < _event.benchmarks.length; index++)
          Padding(
            padding: const EdgeInsets.only(bottom: IronSpacing.s),
            child: Row(
              children: [
                Expanded(child: Text(ArenaRules.benchmarkRanks[index])),
                Text(
                  '${_event.lowerIsBetter ? '≤' : '≥'} '
                  '${_formatValue(_event.benchmarks[index])} ${_event.unit}',
                  style: text.titleSmall?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _personalBest(TextTheme text) => IronPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Personal bests'),
        const SizedBox(height: IronSpacing.m),
        for (final event in ArenaEvent.values)
          Padding(
            padding: const EdgeInsets.only(bottom: IronSpacing.s),
            child: Row(
              children: [
                Expanded(child: Text(event.label)),
                Text(
                  _personalBestLabel(event),
                  style: text.bodyMedium?.copyWith(
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _history(TextTheme text) => IronPanel(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionLabel('Local history'),
        const SizedBox(height: IronSpacing.m),
        if (_record.history.isEmpty)
          Text(
            'Your recorded events will appear here.',
            style: text.bodyMedium?.copyWith(color: IronColors.textMuted),
          )
        else
          for (final attempt in _record.history)
            Padding(
              padding: const EdgeInsets.only(bottom: IronSpacing.s),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${attempt.event.label} · ${_formatResult(attempt)}'),
                  Text(
                    '${_formatDate(attempt.recordedAt)} · '
                    '${attempt.score} pts · Rank ${attempt.rank}/4 — '
                    '${attempt.tier}',
                    style: text.bodySmall?.copyWith(
                      color: IronColors.textMuted,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ),
      ],
    ),
  );

  String _formatResult(ArenaAttempt attempt) =>
      '${_formatValue(attempt.result)} ${attempt.event.unit}';

  String _personalBestLabel(ArenaEvent event) {
    final best = _record.personalBest(event);
    return best == null ? '—' : '${_formatResult(best)} · ${best.score} pts';
  }

  String _formatDate(DateTime dateTime) =>
      dateTime.toLocal().toIso8601String().substring(0, 10);

  String _formatValue(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toString();
}
