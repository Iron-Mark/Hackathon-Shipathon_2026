import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iron_ascent/application/game_session.dart';
import 'package:iron_ascent/data/content_repository.dart';
import 'package:iron_ascent/data/save_codec.dart';
import 'package:iron_ascent/domain/districts/cardio_run_rules.dart';
import 'package:iron_ascent/domain/districts/macro_market_rules.dart';
import 'package:iron_ascent/domain/districts/mobility_temple_rules.dart';
import 'package:iron_ascent/domain/districts/recovery_house_rules.dart';
import 'package:iron_ascent/domain/districts/strength_yard_rules.dart';
import 'package:iron_ascent/domain/player.dart';
import 'package:iron_ascent/features/districts/cardio_run_screen.dart';
import 'package:iron_ascent/features/districts/macro_market_screen.dart';
import 'package:iron_ascent/features/districts/mobility_temple_screen.dart';
import 'package:iron_ascent/features/districts/recovery_house_screen.dart';
import 'package:iron_ascent/features/districts/strength_yard_screen.dart';

import '../support/test_app.dart';
import '../support/test_content.dart';

void main() {
  testWidgets('Cardio Run restores its record after save initialization', (
    tester,
  ) async {
    await _expectSavedRecordLoads(
      tester,
      screen: const CardioRunScreen(),
      recordId: cardioRunRecordId,
      recordJson: const CardioRunRecord(
        sessionsCompleted: 4,
        bestScore: 90,
        lastScore: 75,
        lastDurationSeconds: 57,
      ).toJson(),
      loadedRecord: find.text('4'),
    );
  });

  testWidgets('Macro Market restores its progress after save initialization', (
    tester,
  ) async {
    await _expectSavedRecordLoads(
      tester,
      screen: const MacroMarketScreen(),
      recordId: macroMarketRecordId,
      recordJson: MacroMarketProgress()
          .withHydrationChoice(macroMarketDrinks.first.id)
          .toJson(),
      loadedRecord: find.text('1 / 3'),
    );
  });

  testWidgets('Mobility Temple restores its record after save initialization', (
    tester,
  ) async {
    await _expectSavedRecordLoads(
      tester,
      screen: const MobilityTempleScreen(),
      recordId: 'mobility_temple',
      recordJson: const MobilityTempleRecord(
        completedRuns: 1,
        bestScore: 80,
        lastScore: 80,
        totalScore: 80,
        lastCompletedAt: '2026-12-31T00:00:00.000Z',
      ).toJson(),
      loadedRecord: find.textContaining('1 RUNS'),
    );
  });

  testWidgets('Recovery House restores its record after save initialization', (
    tester,
  ) async {
    await _expectSavedRecordLoads(
      tester,
      screen: const RecoveryHouseScreen(),
      recordId: recoveryHouseRecordId,
      recordJson: RecoveryHouseProgress(
        checkIns: [
          RecoveryCheckIn(
            date: DateTime(2026, 12, 31),
            sleepHours: 7,
            stress: 2,
            fatigue: 3,
            breathingComplete: true,
            hydrationComplete: true,
          ),
        ],
      ).toJson(),
      loadedRecord: find.textContaining('Sleep 7h'),
    );
  });

  testWidgets('Strength Yard restores its record after save initialization', (
    tester,
  ) async {
    final initial = StrengthYardRecord.initial();
    await _expectSavedRecordLoads(
      tester,
      screen: const StrengthYardScreen(),
      recordId: 'strength_yard',
      recordJson: initial
          .copyWith(
            workingLoadsKg: {
              StrengthLift.backSquat.id: 140,
              StrengthLift.benchPress.id: 40,
              StrengthLift.deadlift.id: 80,
            },
          )
          .encode(),
      loadedRecord: find.text('140'),
    );
  });
}

Future<void> _expectSavedRecordLoads(
  WidgetTester tester, {
  required Widget screen,
  required String recordId,
  required String recordJson,
  required Finder loadedRecord,
}) async {
  final seed = SaveGame.newGame(testContent.quest.id);
  final save = seed.copyWith(
    player: seed.player.copyWith(districtRecords: {recordId: recordJson}),
  );
  final repository = _DelayedSaveRepository(save);
  final session = GameSession(
    contentRepository: ContentRepository.preloaded(testContent),
    saveRepository: repository,
  );
  final initialization = session.initialize();

  await tester.pumpWidget(wrap(session, screen));
  await tester.pump();
  expect(repository.loadStarted.isCompleted, isTrue);
  expect(session.phase, SessionPhase.loading);

  repository.allowLoad.complete();
  await tester.pumpAndSettle();
  await initialization;

  expect(session.phase, SessionPhase.menu);
  expect(loadedRecord, findsOneWidget);

  await tester.pumpWidget(const SizedBox.shrink());
  session.dispose();
}

class _DelayedSaveRepository implements SaveRepository {
  _DelayedSaveRepository(this.save);

  final SaveGame save;
  final loadStarted = Completer<void>();
  final allowLoad = Completer<void>();

  @override
  Future<SaveGame?> load() async {
    loadStarted.complete();
    await allowLoad.future;
    return save;
  }

  @override
  Future<void> save(SaveGame save) async {}

  @override
  Future<void> clear() async {}
}
