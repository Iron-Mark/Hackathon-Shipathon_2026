import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iron_ascent/application/game_session.dart';
import 'package:iron_ascent/data/content_repository.dart';
import 'package:iron_ascent/domain/campaign.dart';
import 'package:iron_ascent/domain/player.dart';

import '../support/test_content.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'district feature records persist across leaving the active session',
    () async {
      final repository = _MemorySaveRepository();
      final session = GameSession(
        contentRepository: ContentRepository.preloaded(loadTestContent()),
        saveRepository: repository,
      );
      await session.initialize();
      session.startNewGame();

      final district = await session.travelToDistrict('strength_yard');
      final record = '{"version":1,"best":100}';
      session.saveDistrictRecord(
        'strength_yard',
        record,
        campaignActivity: CampaignActivity.strengthSet,
      );
      await repository.savedThreeTimes.future;
      session.leaveToMenu();

      expect(district.id, 'strength_yard');
      expect(session.activeDistrict.id, 'strength_yard');
      expect(session.readDistrictRecord('strength_yard'), record);
      expect(repository.stored?.activeDistrictId, 'strength_yard');
      expect(
        repository.stored?.player.districtRecords['strength_yard'],
        record,
      );
      expect(repository.stored?.player.xp, 25);
      expect(repository.stored?.player.campaign.completedWeeklyContractIds, {
        'strength_yard',
      });
      expect(repository.stored?.player.campaign.claimedMilestoneIds, {
        'visit_two_districts',
      });
      session.dispose();
    },
  );

  test('reset waits for pending save before clearing progress', () async {
    final repository = _PendingSaveRepository();
    final session = GameSession(
      contentRepository: ContentRepository.preloaded(loadTestContent()),
      saveRepository: repository,
    );
    await session.initialize();
    session.startNewGame();
    await repository.saveStarted.future;

    final reset = session.resetSave();
    final clearCallsBeforeSaveFinishes = repository.clearCalls;

    repository.allowSave.complete();
    await reset;

    expect(clearCallsBeforeSaveFinishes, 0);
    expect(repository.clearCalls, 1);
    expect(await repository.load(), isNull);
    session.dispose();
  });

  test(
    'a new game started during reset is saved after progress is cleared',
    () async {
      final repository = _PendingSaveAndClearRepository();
      final session = GameSession(
        contentRepository: ContentRepository.preloaded(loadTestContent()),
        saveRepository: repository,
      );
      await session.initialize();
      session.startNewGame();
      await repository.firstSaveStarted.future;

      final reset = session.resetSave();
      repository.allowFirstSave.complete();
      await repository.clearStarted.future;

      session.startNewGame();
      repository.allowClear.complete();
      await reset;
      await repository.secondSaveStarted.future;

      expect(repository.stored, isNotNull);
      expect(repository.stored?.player.xp, session.player.xp);
      session.dispose();
    },
  );

  test('travel cannot restore a save after a reset', () async {
    final bundle = _DelayedDistrictBundle();
    final repository = _MemorySaveRepository();
    final session = GameSession(
      contentRepository: ContentRepository(bundle: bundle),
      saveRepository: repository,
    );
    await session.initialize();
    session.startNewGame();

    final travel = session.travelToDistrict('strength_yard');
    await bundle.districtLoadStarted.future;
    await session.resetSave();
    bundle.allowDistrictLoad.complete();

    await expectLater(travel, throwsA(isA<StateError>()));
    expect(session.hasExistingSave, isFalse);
    expect(session.activeDistrict.id, 'hypertrophy_gym');
    expect(repository.stored, isNull);
    session.dispose();
  });
}

class _DelayedDistrictBundle extends CachingAssetBundle {
  static const _delayedPath = 'assets/data/districts/strength_yard.json';

  final districtLoadStarted = Completer<void>();
  final allowDistrictLoad = Completer<void>();

  @override
  Future<ByteData> load(String key) async {
    if (key == _delayedPath) {
      districtLoadStarted.complete();
      await allowDistrictLoad.future;
    }
    return rootBundle.load(key);
  }
}

class _MemorySaveRepository implements SaveRepository {
  final savedThreeTimes = Completer<void>();
  SaveGame? stored;
  var _saveCalls = 0;

  @override
  Future<SaveGame?> load() async => stored;

  @override
  Future<void> save(SaveGame save) async {
    stored = save;
    if (++_saveCalls == 3) savedThreeTimes.complete();
  }

  @override
  Future<void> clear() async => stored = null;
}

class _PendingSaveRepository implements SaveRepository {
  final saveStarted = Completer<void>();
  final allowSave = Completer<void>();
  SaveGame? stored;
  int clearCalls = 0;

  @override
  Future<SaveGame?> load() async => stored;

  @override
  Future<void> save(SaveGame save) async {
    saveStarted.complete();
    await allowSave.future;
    stored = save;
  }

  @override
  Future<void> clear() async {
    clearCalls++;
    stored = null;
  }
}

class _PendingSaveAndClearRepository implements SaveRepository {
  final firstSaveStarted = Completer<void>();
  final allowFirstSave = Completer<void>();
  final clearStarted = Completer<void>();
  final allowClear = Completer<void>();
  final secondSaveStarted = Completer<void>();
  SaveGame? stored;
  var _saveCalls = 0;

  @override
  Future<SaveGame?> load() async => stored;

  @override
  Future<void> save(SaveGame save) async {
    if (++_saveCalls == 1) {
      firstSaveStarted.complete();
      await allowFirstSave.future;
    } else {
      secondSaveStarted.complete();
    }
    stored = save;
  }

  @override
  Future<void> clear() async {
    clearStarted.complete();
    await allowClear.future;
    stored = null;
  }
}
