import 'package:flutter_test/flutter_test.dart';
import 'package:iron_ascent/domain/districts/recovery_house_rules.dart';

void main() {
  RecoveryCheckIn checkIn(
    DateTime date, {
    int sleepHours = 8,
    int stress = 2,
    int fatigue = 2,
    bool breathing = false,
    bool hydration = false,
  }) => RecoveryCheckIn(
    date: date,
    sleepHours: sleepHours,
    stress: stress,
    fatigue: fatigue,
    breathingComplete: breathing,
    hydrationComplete: hydration,
  );

  group('training suggestion', () {
    test(
      'suggests a deload for high fatigue or high stress with short sleep',
      () {
        expect(
          checkIn(DateTime(2026, 12, 31), fatigue: 4).trainingSuggestion,
          RecoveryTrainingSuggestion.considerDeload,
        );
        expect(
          checkIn(
            DateTime(2026, 12, 31),
            sleepHours: 6,
            stress: 4,
          ).trainingSuggestion,
          RecoveryTrainingSuggestion.considerDeload,
        );
      },
    );

    test('keeps the normal plan suggestion outside the thresholds', () {
      expect(
        checkIn(
          DateTime(2026, 12, 31),
          sleepHours: 6,
          stress: 3,
          fatigue: 3,
        ).trainingSuggestion,
        RecoveryTrainingSuggestion.maintainPlan,
      );
    });
  });

  group('progress record', () {
    test('replaces a same-day check-in without inflating progress', () {
      final date = DateTime(2026, 12, 31, 18);
      final progress = RecoveryHouseProgress().withCheckIn(checkIn(date));
      final updated = progress.withCheckIn(
        checkIn(date, breathing: true, hydration: true),
      );

      expect(updated.checkIns, hasLength(1));
      expect(updated.checkIns.single.breathingComplete, isTrue);
      expect(updated.checkIns.single.hydrationComplete, isTrue);
      expect(updated.checkIns.single.date, DateTime(2026, 12, 31));
    });

    test('counts consecutive days and tolerates a check-in later today', () {
      final progress = RecoveryHouseProgress(
        checkIns: [
          checkIn(DateTime(2026, 12, 29)),
          checkIn(DateTime(2026, 12, 30)),
        ],
      );
      expect(progress.currentStreak(DateTime(2026, 12, 30)), 2);
      expect(progress.currentStreak(DateTime(2026, 12, 31)), 2);
      expect(progress.currentStreak(DateTime(2027, 1, 2)), 0);
    });

    test('round-trips the versioned record and check-in values', () {
      final progress = RecoveryHouseProgress().withCheckIn(
        checkIn(
          DateTime(2026, 12, 31),
          sleepHours: 7,
          stress: 4,
          fatigue: 3,
          breathing: true,
        ),
      );

      final json = progress.toJson();
      expect(json, contains('"version":1'));
      final decoded = RecoveryHouseProgress.fromJson(json);
      expect(decoded.checkIns, hasLength(1));
      expect(decoded.checkIns.single.sleepHours, 7);
      expect(decoded.checkIns.single.stress, 4);
      expect(decoded.checkIns.single.fatigue, 3);
      expect(decoded.checkIns.single.breathingComplete, isTrue);
      expect(decoded.checkIns.single.hydrationComplete, isFalse);
    });

    test('keeps only the latest 365 check-ins', () {
      final checkIns = [
        for (var day = 0; day < RecoveryHouseProgress.maxCheckIns + 5; day++)
          checkIn(DateTime(2026, 1, 1).add(Duration(days: day))),
      ];
      final progress = RecoveryHouseProgress(checkIns: checkIns);

      expect(progress.checkIns, hasLength(RecoveryHouseProgress.maxCheckIns));
      expect(progress.checkIns.first.date, DateTime(2026, 1, 6));
      expect(progress.checkIns.last.date, DateTime(2027, 1, 5));
    });

    test('rejects records from an unsupported version', () {
      expect(
        () => RecoveryHouseProgress.fromJson('{"version":2,"checkIns":[]}'),
        throwsFormatException,
      );
    });
  });
}
