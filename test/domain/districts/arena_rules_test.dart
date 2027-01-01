import 'package:flutter_test/flutter_test.dart';
import 'package:iron_ascent/domain/districts/arena_rules.dart';

void main() {
  group('ArenaRules', () {
    test('scores strength and hybrid upward against fixed benchmarks', () {
      final strength = ArenaRules.evaluate(
        ArenaEvent.strength,
        160,
        recordedAt: DateTime.utc(2026, 12, 31),
      );
      final hybrid = ArenaRules.evaluate(ArenaEvent.hybrid, 100);

      expect(strength.score, 800);
      expect(strength.rank, 3);
      expect(strength.tier, 'Vanguard');
      expect(hybrid.score, 1000);
      expect(hybrid.rank, 4);
      expect(hybrid.tier, 'Apex');
    });

    test(
      'scores faster endurance times higher and assigns rank at boundaries',
      () {
        final atBenchmark = ArenaRules.evaluate(ArenaEvent.endurance, 27);
        final faster = ArenaRules.evaluate(ArenaEvent.endurance, 22);

        expect(atBenchmark.rank, 2);
        expect(faster.rank, 3);
        expect(faster.score, greaterThan(atBenchmark.score));
        expect(ArenaRules.evaluate(ArenaEvent.endurance, 60).score, 0);
        expect(ArenaRules.evaluate(ArenaEvent.endurance, 10).score, 1000);
      },
    );

    test('returns unranked below the entry benchmark', () {
      final attempt = ArenaRules.evaluate(ArenaEvent.strength, 79.9);

      expect(attempt.rank, 0);
      expect(attempt.tier, 'Unranked');
      expect(attempt.score, greaterThan(0));
    });

    test('rejects non-positive and non-finite results', () {
      for (final result in [0.0, -1.0, double.nan, double.infinity]) {
        expect(
          () => ArenaRules.evaluate(ArenaEvent.hybrid, result),
          throwsArgumentError,
        );
      }
    });
  });

  group('ArenaRecord', () {
    test(
      'round-trips versioned local history and finds best score per event',
      () {
        final recordedAt = DateTime.utc(2026, 12, 31, 12);
        final record = ArenaRecord()
            .add(
              ArenaRules.evaluate(
                ArenaEvent.strength,
                120,
                recordedAt: recordedAt,
              ),
            )
            .add(
              ArenaRules.evaluate(
                ArenaEvent.strength,
                160,
                recordedAt: recordedAt.add(const Duration(days: 1)),
              ),
            );
        final json = record.toJson();
        final decoded = ArenaRecord.fromJson(json);

        expect(json, contains('"version":1'));
        expect(decoded.history, hasLength(2));
        expect(decoded.history.first.result, 160);
        expect(decoded.personalBest(ArenaEvent.strength)?.score, 800);
        expect(decoded.personalBest(ArenaEvent.endurance), isNull);
      },
    );

    test('keeps only the latest fifty attempts', () {
      var record = ArenaRecord();
      for (var index = 1; index <= ArenaRecord.maxHistory + 10; index++) {
        record = record.add(
          ArenaRules.evaluate(
            ArenaEvent.hybrid,
            index.toDouble(),
            recordedAt: DateTime.utc(2026, 12, 31),
          ),
        );
      }

      expect(record.history, hasLength(ArenaRecord.maxHistory));
      expect(record.history.first.result, 60);
      expect(record.history.last.result, 11);
    });

    test('rejects unsupported or malformed record versions', () {
      expect(
        () => ArenaRecord.fromJson('{"version":2,"history":[]}'),
        throwsFormatException,
      );
      expect(
        () =>
            ArenaRecord.fromJson('{"version":1,"history":[{"event":"bogus"}]}'),
        throwsFormatException,
      );
    });
  });
}
