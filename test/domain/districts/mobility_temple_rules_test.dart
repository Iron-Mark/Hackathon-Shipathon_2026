import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:iron_ascent/domain/districts/mobility_temple_rules.dart';

void main() {
  group('readiness', () {
    test('a pause choice does not start the challenge', () {
      expect(MobilityTempleRules.canContinue(MobilityPace.pause), isFalse);
      expect(MobilityTempleRules.canContinue(MobilityPace.steady), isTrue);
      expect(MobilityTempleRules.canContinue(MobilityPace.gentle), isTrue);
    });
  });

  group('movement quality score', () {
    test('scores both stations without penalizing a gentle pace', () {
      expect(
        MobilityTempleRules.score(
          range: MobilityQuality.controlled,
          balance: MobilityQuality.controlled,
        ),
        100,
      );
      expect(
        MobilityTempleRules.score(
          range: MobilityQuality.adjusted,
          balance: MobilityQuality.controlled,
        ),
        75,
      );
      expect(
        MobilityTempleRules.score(
          range: MobilityQuality.stopped,
          balance: MobilityQuality.adjusted,
        ),
        25,
      );
      expect(
        MobilityTempleRules.score(
          range: MobilityQuality.stopped,
          balance: MobilityQuality.stopped,
        ),
        0,
      );
    });
  });

  group('progress record', () {
    test('round trips versioned JSON and updates lifetime progress', () {
      final first = MobilityTempleRecord.empty.recordRun(
        75,
        '2026-12-31T12:00:00.000Z',
      );
      final second = first.recordRun(50, '2026-12-31T13:00:00.000Z');
      final json = second.toJson();
      final decoded = MobilityTempleRecord.fromJson(json);

      expect(jsonDecode(json)['version'], MobilityTempleRecord.version);
      expect(decoded.completedRuns, 2);
      expect(decoded.bestScore, 75);
      expect(decoded.lastScore, 50);
      expect(decoded.totalScore, 125);
      expect(decoded.averageScore, 63);
      expect(decoded.lastCompletedAt, '2026-12-31T13:00:00.000Z');
    });

    test('rejects unknown versions and malformed progress values', () {
      expect(
        () => MobilityTempleRecord.fromJson('{"version":99}'),
        throwsFormatException,
      );
      expect(
        () => MobilityTempleRecord.fromJson(
          '{"version":1,"completedRuns":-1,"bestScore":0,'
          '"lastScore":0,"totalScore":0,"lastCompletedAt":null}',
        ),
        throwsFormatException,
      );
    });

    test('rejects scores outside the challenge range', () {
      expect(
        () => MobilityTempleRecord.empty.recordRun(101, 'now'),
        throwsRangeError,
      );
    });
  });
}
