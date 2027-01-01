import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:iron_ascent/application/game_session.dart';
import 'package:iron_ascent/data/content_repository.dart';
import 'package:iron_ascent/data/save_repositories.dart';

import '../support/test_content.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('backup export and restore use the local save repository', () async {
    final repository = InMemorySaveRepository();
    final session = GameSession(
      contentRepository: ContentRepository.preloaded(loadTestContent()),
      saveRepository: repository,
    );
    await session.initialize();
    expect(session.exportSaveBackup(), isNull);

    session.startNewGame();
    session.inspectExercise(incline);
    final backup =
        jsonDecode(session.exportSaveBackup()!) as Map<String, dynamic>;
    (backup['player'] as Map<String, dynamic>)['xp'] = 35;
    backup['activeDistrictId'] = 'strength_yard';

    await session.restoreSaveBackup(
      session.decodeSaveBackup(jsonEncode(backup)),
    );

    expect(session.player.xp, 35);
    expect(session.activeDistrict.id, 'strength_yard');
    expect(session.engine.state.activeDistrictId, 'strength_yard');
    expect((await repository.load())?.player.xp, 35);
    session.dispose();
  });
}
