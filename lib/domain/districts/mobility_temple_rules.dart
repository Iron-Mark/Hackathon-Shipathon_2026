import 'dart:convert';

enum MobilityPace { steady, gentle, pause }

enum MobilityQuality { controlled, adjusted, stopped }

/// The saved, versioned progress for the Mobility Temple challenge.
class MobilityTempleRecord {
  const MobilityTempleRecord({
    required this.completedRuns,
    required this.bestScore,
    required this.lastScore,
    required this.totalScore,
    required this.lastCompletedAt,
  });

  static const version = 1;
  static const empty = MobilityTempleRecord(
    completedRuns: 0,
    bestScore: 0,
    lastScore: 0,
    totalScore: 0,
    lastCompletedAt: null,
  );

  final int completedRuns;
  final int bestScore;
  final int lastScore;
  final int totalScore;
  final String? lastCompletedAt;

  int get averageScore =>
      completedRuns == 0 ? 0 : (totalScore / completedRuns).round();

  factory MobilityTempleRecord.fromJson(String source) {
    final decoded = jsonDecode(source);
    if (decoded is! Map<String, dynamic> || decoded['version'] != version) {
      throw const FormatException('Unsupported Mobility Temple record');
    }

    final runs = decoded['completedRuns'];
    final best = decoded['bestScore'];
    final last = decoded['lastScore'];
    final total = decoded['totalScore'];
    final completedAt = decoded['lastCompletedAt'];
    if (runs is! int ||
        runs < 0 ||
        best is! int ||
        best < 0 ||
        best > 100 ||
        last is! int ||
        last < 0 ||
        last > 100 ||
        total is! int ||
        total < 0 ||
        (completedAt != null && completedAt is! String)) {
      throw const FormatException('Invalid Mobility Temple record');
    }
    return MobilityTempleRecord(
      completedRuns: runs,
      bestScore: best,
      lastScore: last,
      totalScore: total,
      lastCompletedAt: completedAt as String?,
    );
  }

  String toJson() => jsonEncode({
    'version': version,
    'completedRuns': completedRuns,
    'bestScore': bestScore,
    'lastScore': lastScore,
    'totalScore': totalScore,
    'lastCompletedAt': lastCompletedAt,
  });

  MobilityTempleRecord recordRun(int score, String completedAt) {
    if (score < 0 || score > 100) {
      throw RangeError.range(score, 0, 100, 'score');
    }
    return MobilityTempleRecord(
      completedRuns: completedRuns + 1,
      bestScore: score > bestScore ? score : bestScore,
      lastScore: score,
      totalScore: totalScore + score,
      lastCompletedAt: completedAt,
    );
  }
}

/// Rules for the player-reported movement-quality challenge.
abstract final class MobilityTempleRules {
  static bool canContinue(MobilityPace pace) => pace != MobilityPace.pause;

  static int qualityPoints(MobilityQuality quality) => switch (quality) {
    MobilityQuality.controlled => 2,
    MobilityQuality.adjusted => 1,
    MobilityQuality.stopped => 0,
  };

  /// Each of the two stations contributes up to 50 points.
  static int score({
    required MobilityQuality range,
    required MobilityQuality balance,
  }) => (qualityPoints(range) + qualityPoints(balance)) * 25;
}
