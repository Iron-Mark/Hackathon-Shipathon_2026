import 'dart:convert';

enum CardioPaceZone { easy, steady, tempo, strong }

extension CardioPaceZoneDetails on CardioPaceZone {
  String get label => switch (this) {
    CardioPaceZone.easy => 'EASY',
    CardioPaceZone.steady => 'STEADY',
    CardioPaceZone.tempo => 'TEMPO',
    CardioPaceZone.strong => 'STRONG',
  };

  String get description => switch (this) {
    CardioPaceZone.easy => 'Reset your pace',
    CardioPaceZone.steady => 'Controlled and even',
    CardioPaceZone.tempo => 'Challenging, sustainable',
    CardioPaceZone.strong => 'Brief, focused push',
  };
}

enum CardioIntervalKind { work, recovery }

class CardioInterval {
  const CardioInterval.work(this.durationSeconds, this.targetZone)
    : kind = CardioIntervalKind.work;
  const CardioInterval.recovery(this.durationSeconds)
    : kind = CardioIntervalKind.recovery,
      targetZone = CardioPaceZone.easy;

  final CardioIntervalKind kind;
  final int durationSeconds;
  final CardioPaceZone targetZone;

  bool get isWork => kind == CardioIntervalKind.work;
}

class CardioRunRules {
  static const intervals = [
    CardioInterval.work(15, CardioPaceZone.steady),
    CardioInterval.recovery(6),
    CardioInterval.work(15, CardioPaceZone.tempo),
    CardioInterval.recovery(6),
    CardioInterval.work(15, CardioPaceZone.strong),
  ];

  static int get totalDurationSeconds =>
      intervals.fold(0, (total, interval) => total + interval.durationSeconds);

  static int get totalWorkSeconds => intervals
      .where((interval) => interval.isWork)
      .fold(0, (total, interval) => total + interval.durationSeconds);
}

class CardioRunProgress {
  const CardioRunProgress._({
    required this.intervalIndex,
    required this.secondsRemaining,
    required this.elapsedSeconds,
    required this.workSeconds,
    required this.matchedWorkSeconds,
    required this.selectedZone,
  });

  factory CardioRunProgress.start() => CardioRunProgress._(
    intervalIndex: 0,
    secondsRemaining: CardioRunRules.intervals[0].durationSeconds,
    elapsedSeconds: 0,
    workSeconds: 0,
    matchedWorkSeconds: 0,
    selectedZone: CardioPaceZone.easy,
  );

  final int intervalIndex;
  final int secondsRemaining;
  final int elapsedSeconds;
  final int workSeconds;
  final int matchedWorkSeconds;
  final CardioPaceZone selectedZone;

  bool get isComplete => intervalIndex >= CardioRunRules.intervals.length;
  CardioInterval? get currentInterval =>
      isComplete ? null : CardioRunRules.intervals[intervalIndex];
  bool get isWork => currentInterval?.isWork ?? false;
  int get score =>
      workSeconds == 0 ? 0 : (matchedWorkSeconds * 100 / workSeconds).round();

  CardioRunProgress selectPace(CardioPaceZone zone) {
    if (isComplete || !isWork) return this;
    return CardioRunProgress._(
      intervalIndex: intervalIndex,
      secondsRemaining: secondsRemaining,
      elapsedSeconds: elapsedSeconds,
      workSeconds: workSeconds,
      matchedWorkSeconds: matchedWorkSeconds,
      selectedZone: zone,
    );
  }

  CardioRunProgress tick() {
    if (isComplete) return this;

    final interval = currentInterval!;
    final nextElapsed = elapsedSeconds + 1;
    final nextWork = workSeconds + (interval.isWork ? 1 : 0);
    final nextMatched =
        matchedWorkSeconds +
        (interval.isWork && selectedZone == interval.targetZone ? 1 : 0);
    if (secondsRemaining > 1) {
      return CardioRunProgress._(
        intervalIndex: intervalIndex,
        secondsRemaining: secondsRemaining - 1,
        elapsedSeconds: nextElapsed,
        workSeconds: nextWork,
        matchedWorkSeconds: nextMatched,
        selectedZone: selectedZone,
      );
    }

    final nextIndex = intervalIndex + 1;
    if (nextIndex >= CardioRunRules.intervals.length) {
      return CardioRunProgress._(
        intervalIndex: nextIndex,
        secondsRemaining: 0,
        elapsedSeconds: nextElapsed,
        workSeconds: nextWork,
        matchedWorkSeconds: nextMatched,
        selectedZone: CardioPaceZone.easy,
      );
    }
    return CardioRunProgress._(
      intervalIndex: nextIndex,
      secondsRemaining: CardioRunRules.intervals[nextIndex].durationSeconds,
      elapsedSeconds: nextElapsed,
      workSeconds: nextWork,
      matchedWorkSeconds: nextMatched,
      selectedZone: CardioPaceZone.easy,
    );
  }
}

class CardioRunRecord {
  const CardioRunRecord({
    this.sessionsCompleted = 0,
    this.bestScore = 0,
    this.lastScore = 0,
    this.lastDurationSeconds = 0,
  });

  static const version = 1;

  final int sessionsCompleted;
  final int bestScore;
  final int lastScore;
  final int lastDurationSeconds;

  factory CardioRunRecord.fromJson(String? json) {
    if (json == null) return const CardioRunRecord();
    final decoded = jsonDecode(json);
    if (decoded is! Map<String, dynamic> || decoded['version'] != version) {
      throw const FormatException('Unsupported Cardio Run record.');
    }

    final sessions = decoded['sessionsCompleted'];
    final best = decoded['bestScore'];
    final last = decoded['lastScore'];
    final duration = decoded['lastDurationSeconds'];
    if (sessions is! int ||
        sessions < 0 ||
        best is! int ||
        best < 0 ||
        best > 100 ||
        last is! int ||
        last < 0 ||
        last > 100 ||
        duration is! int ||
        duration < 0) {
      throw const FormatException('Invalid Cardio Run record values.');
    }
    return CardioRunRecord(
      sessionsCompleted: sessions,
      bestScore: best,
      lastScore: last,
      lastDurationSeconds: duration,
    );
  }

  CardioRunRecord completedRun({
    required int score,
    required int durationSeconds,
  }) {
    if (score < 0 || score > 100 || durationSeconds < 1) {
      throw ArgumentError('Invalid completed Cardio Run result.');
    }
    return CardioRunRecord(
      sessionsCompleted: sessionsCompleted + 1,
      bestScore: score > bestScore ? score : bestScore,
      lastScore: score,
      lastDurationSeconds: durationSeconds,
    );
  }

  String toJson() => jsonEncode({
    'version': version,
    'sessionsCompleted': sessionsCompleted,
    'bestScore': bestScore,
    'lastScore': lastScore,
    'lastDurationSeconds': lastDurationSeconds,
  });
}
