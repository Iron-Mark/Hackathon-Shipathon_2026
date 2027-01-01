import 'package:flutter_test/flutter_test.dart';
import 'package:iron_ascent/domain/districts/cardio_run_rules.dart';

void main() {
  group('CardioRunRules', () {
    test('builds a short progressive work and recovery plan', () {
      expect(CardioRunRules.totalDurationSeconds, 57);
      expect(CardioRunRules.totalWorkSeconds, 45);
      expect(
        CardioRunRules.intervals
            .where((interval) => interval.isWork)
            .map((interval) => interval.targetZone),
        [CardioPaceZone.steady, CardioPaceZone.tempo, CardioPaceZone.strong],
      );
      expect(
        CardioRunRules.intervals
            .where((interval) => !interval.isWork)
            .every((interval) => interval.targetZone == CardioPaceZone.easy),
        isTrue,
      );
    });

    test('counts only work seconds held at the target pace', () {
      var run = CardioRunProgress.start().selectPace(CardioPaceZone.steady);
      for (var second = 0; second < 15; second++) {
        run = run.tick();
      }

      expect(run.isWork, isFalse);
      expect(run.secondsRemaining, 6);
      expect(run.workSeconds, 15);
      expect(run.matchedWorkSeconds, 15);
      expect(run.selectPace(CardioPaceZone.strong), same(run));
    });

    test('completes all intervals and scores matched pacing', () {
      var run = CardioRunProgress.start();
      for (final interval in CardioRunRules.intervals) {
        if (interval.isWork) run = run.selectPace(interval.targetZone);
        for (var second = 0; second < interval.durationSeconds; second++) {
          run = run.tick();
        }
      }

      expect(run.isComplete, isTrue);
      expect(run.currentInterval, isNull);
      expect(run.elapsedSeconds, CardioRunRules.totalDurationSeconds);
      expect(run.workSeconds, CardioRunRules.totalWorkSeconds);
      expect(run.matchedWorkSeconds, CardioRunRules.totalWorkSeconds);
      expect(run.score, 100);
      expect(run.tick(), same(run));
    });

    test('leaving the default easy pace earns no matched work seconds', () {
      var run = CardioRunProgress.start();
      for (var second = 0; second < 15; second++) {
        run = run.tick();
      }

      expect(run.matchedWorkSeconds, 0);
      expect(run.score, 0);
    });
  });

  group('CardioRunRecord', () {
    test('round trips the versioned record and preserves the best score', () {
      final first = const CardioRunRecord().completedRun(
        score: 82,
        durationSeconds: 57,
      );
      final second = first.completedRun(score: 74, durationSeconds: 60);
      final restored = CardioRunRecord.fromJson(second.toJson());

      expect(restored.sessionsCompleted, 2);
      expect(restored.bestScore, 82);
      expect(restored.lastScore, 74);
      expect(restored.lastDurationSeconds, 60);
    });

    test('starts empty when no record exists', () {
      expect(CardioRunRecord.fromJson(null).sessionsCompleted, 0);
    });

    test('rejects unknown versions and invalid scores', () {
      expect(
        () => CardioRunRecord.fromJson(
          '{"version":2,"sessionsCompleted":0,"bestScore":0,'
          '"lastScore":0,"lastDurationSeconds":0}',
        ),
        throwsFormatException,
      );
      expect(
        () => CardioRunRecord.fromJson(
          '{"version":1,"sessionsCompleted":0,"bestScore":101,'
          '"lastScore":0,"lastDurationSeconds":0}',
        ),
        throwsFormatException,
      );
    });
  });
}
