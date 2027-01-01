import 'package:flutter_test/flutter_test.dart';
import 'package:iron_ascent/domain/districts/strength_yard_rules.dart';

void main() {
  group('Strength Yard rules', () {
    test('builds a three-step warm-up ramp below the working load', () {
      final ramp = StrengthYardRules.warmupRamp(60, 2.5);

      expect(ramp.map((set) => set.loadKg), [25, 35, 47.5]);
      expect(ramp.map((set) => set.reps), [5, 3, 2]);
      expect(ramp.every((set) => set.loadKg < 60), isTrue);
      expect(StrengthYardRules.warmupRamp(5, 2.5), hasLength(1));
    });

    test(
      'progresses completed fives, holds partials, and backs off misses',
      () {
        final initial = StrengthYardRecord.initial();

        final completed = StrengthYardRules.logWorkingSet(
          initial,
          lift: StrengthLift.backSquat,
          reps: 5,
          recordedAt: DateTime.utc(2026, 12, 31),
        );
        expect(completed.nextWorkingLoadKg, 62.5);

        final partial = StrengthYardRules.logWorkingSet(
          initial,
          lift: StrengthLift.backSquat,
          reps: 4,
          recordedAt: DateTime.utc(2026, 12, 31),
        );
        expect(partial.nextWorkingLoadKg, 60);

        final miss = StrengthYardRules.logWorkingSet(
          initial,
          lift: StrengthLift.backSquat,
          reps: 2,
          recordedAt: DateTime.utc(2026, 12, 31),
        );
        expect(miss.nextWorkingLoadKg, 57.5);
      },
    );

    test('records a lift PR and serializes the versioned training log', () {
      final at = DateTime.utc(2026, 12, 31, 12);
      final result = StrengthYardRules.logWorkingSet(
        StrengthYardRecord.initial(),
        lift: StrengthLift.benchPress,
        reps: 5,
        recordedAt: at,
      );

      expect(result.isPersonalRecord, isTrue);
      expect(result.record.personalRecordsKg['bench_press'], 40);
      expect(result.record.logs.single.recordedAtUtc, at);

      final decoded = StrengthYardRecord.decode(result.record.encode());
      expect(decoded.version, StrengthYardRecord.currentVersion);
      expect(decoded.selectedLiftId, StrengthLift.backSquat.id);
      expect(decoded.workingLoadsKg['bench_press'], 42.5);
      expect(decoded.personalRecordsKg['bench_press'], 40);
      expect(decoded.logs.single.liftId, 'bench_press');
      expect(decoded.logs.single.reps, 5);
      expect(decoded.logs.single.isPersonalRecord, isTrue);
    });

    test('keeps only the latest one hundred set logs', () {
      var record = StrengthYardRecord.initial();
      for (
        var index = 0;
        index < StrengthYardRecord.maxLogEntries + 5;
        index++
      ) {
        record = StrengthYardRules.logWorkingSet(
          record,
          lift: StrengthLift.backSquat,
          reps: 5,
          recordedAt: DateTime.utc(2026, 12, 31).add(Duration(seconds: index)),
        ).record;
      }

      expect(record.logs, hasLength(StrengthYardRecord.maxLogEntries));
      expect(
        record.logs.first.recordedAtUtc,
        DateTime.utc(2026, 12, 31, 0, 0, 5),
      );
      expect(
        record.logs.last.recordedAtUtc,
        DateTime.utc(2026, 12, 31, 0, 1, 44),
      );
    });

    test('rejects unsupported record versions and invalid rep counts', () {
      expect(
        () => StrengthYardRecord.decode(
          '{"version":2,"selectedLiftId":"back_squat",'
          '"workingLoadsKg":{},"personalRecordsKg":{},"logs":[]}',
        ),
        throwsFormatException,
      );
      expect(
        () => StrengthYardRules.logWorkingSet(
          StrengthYardRecord.initial(),
          lift: StrengthLift.backSquat,
          reps: 16,
          recordedAt: DateTime.utc(2026, 12, 31),
        ),
        throwsArgumentError,
      );
    });
  });
}
