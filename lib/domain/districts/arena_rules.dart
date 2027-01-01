import 'dart:convert';

enum ArenaEvent {
  strength(
    label: 'Strength',
    metric: 'Total lifted',
    unit: 'kg',
    guidance: 'Enter your combined squat, bench and deadlift total.',
    benchmarks: [80, 120, 160, 200],
    lowerIsBetter: false,
    maxScoreValue: 200,
  ),
  endurance(
    label: 'Endurance',
    metric: '5K time',
    unit: 'minutes',
    guidance: 'Enter your 5K finish time in minutes.',
    benchmarks: [32, 27, 22, 18],
    lowerIsBetter: true,
    maxScoreValue: 18,
  ),
  hybrid(
    label: 'Hybrid',
    metric: '10-minute work',
    unit: 'reps',
    guidance: 'Enter total reps completed in a 10-minute workout.',
    benchmarks: [40, 60, 80, 100],
    lowerIsBetter: false,
    maxScoreValue: 100,
  );

  const ArenaEvent({
    required this.label,
    required this.metric,
    required this.unit,
    required this.guidance,
    required this.benchmarks,
    required this.lowerIsBetter,
    required this.maxScoreValue,
  });

  final String label;
  final String metric;
  final String unit;
  final String guidance;
  final List<double> benchmarks;
  final bool lowerIsBetter;
  final double maxScoreValue;

  String get inputLabel => '$metric ($unit)';
}

const arenaTierLabels = ['Unranked', 'Rookie', 'Contender', 'Vanguard', 'Apex'];

class ArenaAttempt {
  const ArenaAttempt({
    required this.event,
    required this.result,
    required this.recordedAt,
  });

  final ArenaEvent event;
  final double result;
  final DateTime recordedAt;

  int get score => ArenaRules.score(event, result);
  int get rank => ArenaRules.rank(event, result);
  String get tier => arenaTierLabels[rank];
}

class ArenaRecord {
  ArenaRecord([Iterable<ArenaAttempt> history = const []])
    : history = List.unmodifiable(history.take(maxHistory));

  static const schemaVersion = 1;
  static const maxHistory = 50;
  final List<ArenaAttempt> history;

  ArenaRecord add(ArenaAttempt attempt) => ArenaRecord([attempt, ...history]);

  ArenaAttempt? personalBest(ArenaEvent event) {
    ArenaAttempt? best;
    for (final attempt in history) {
      if (attempt.event == event &&
          (best == null || attempt.score > best.score)) {
        best = attempt;
      }
    }
    return best;
  }

  String toJson() => jsonEncode({
    'version': schemaVersion,
    'history': [
      for (final attempt in history)
        {
          'event': attempt.event.name,
          'result': attempt.result,
          'recordedAt': attempt.recordedAt.toUtc().toIso8601String(),
        },
    ],
  });

  factory ArenaRecord.fromJson(String json) {
    final decoded = jsonDecode(json);
    if (decoded is! Map ||
        decoded['version'] != schemaVersion ||
        decoded['history'] is! List ||
        (decoded['history'] as List).length > maxHistory) {
      throw const FormatException('Unsupported arena record');
    }

    final history = <ArenaAttempt>[];
    for (final raw in decoded['history'] as List) {
      if (raw is! Map ||
          raw['event'] is! String ||
          raw['result'] is! num ||
          raw['recordedAt'] is! String) {
        throw const FormatException('Invalid arena history entry');
      }
      final eventName = raw['event'] as String;
      final event = ArenaEvent.values.where((value) => value.name == eventName);
      final result = (raw['result'] as num).toDouble();
      final recordedAt = DateTime.tryParse(raw['recordedAt'] as String);
      if (event.isEmpty ||
          !result.isFinite ||
          result <= 0 ||
          recordedAt == null) {
        throw const FormatException('Invalid arena history entry');
      }
      history.add(
        ArenaAttempt(
          event: event.first,
          result: result,
          recordedAt: recordedAt,
        ),
      );
    }
    return ArenaRecord(history);
  }
}

class ArenaRules {
  const ArenaRules._();

  static const benchmarkRanks = ['Rookie', 'Contender', 'Vanguard', 'Apex'];

  static ArenaAttempt evaluate(
    ArenaEvent event,
    double result, {
    DateTime? recordedAt,
  }) {
    if (!result.isFinite || result <= 0) {
      throw ArgumentError.value(
        result,
        'result',
        'Result must be a positive finite number',
      );
    }
    return ArenaAttempt(
      event: event,
      result: result,
      recordedAt: recordedAt ?? DateTime.now().toUtc(),
    );
  }

  static int score(ArenaEvent event, double result) {
    final rawScore = event.lowerIsBetter
        ? (40 - result) / (40 - event.maxScoreValue) * 1000
        : result / event.maxScoreValue * 1000;
    return rawScore.round().clamp(0, 1000).toInt();
  }

  static int rank(ArenaEvent event, double result) {
    var rank = 0;
    for (final benchmark in event.benchmarks) {
      final reached = event.lowerIsBetter
          ? result <= benchmark
          : result >= benchmark;
      if (reached) rank++;
    }
    return rank;
  }
}
