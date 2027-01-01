import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:iron_ascent/application/game_session.dart';
import 'package:iron_ascent/data/content_repository.dart';
import 'package:iron_ascent/data/save_codec.dart';
import 'package:iron_ascent/domain/districts/arena_rules.dart';
import 'package:iron_ascent/domain/player.dart';
import 'package:iron_ascent/features/districts/arena_screen.dart';

import '../support/test_app.dart';
import '../support/test_content.dart';

void main() {
  testWidgets('loads the Arena record after async save initialization', (
    tester,
  ) async {
    final seed = SaveGame.newGame(testContent.quest.id);
    final savedRecord = ArenaRecord([
      ArenaRules.evaluate(
        ArenaEvent.strength,
        190,
        recordedAt: DateTime.utc(2026, 12, 31),
      ),
    ]).toJson();
    final save = seed.copyWith(
      player: seed.player.copyWith(districtRecords: {'arena': savedRecord}),
    );
    final repository = _DelayedSaveRepository(save);
    final session = GameSession(
      contentRepository: ContentRepository.preloaded(testContent),
      saveRepository: repository,
    );
    final initialization = session.initialize();

    await tester.pumpWidget(wrap(session, const ArenaScreen()));
    await tester.pump();
    expect(repository.loadStarted.isCompleted, isTrue);
    expect(find.textContaining('No game save is available'), findsOneWidget);

    repository.allowLoad.complete();
    await tester.pumpAndSettle();
    await initialization;

    expect(session.phase, SessionPhase.menu);
    expect(find.text('Strength · 190 kg'), findsOneWidget);
    expect(find.textContaining('No game save is available'), findsNothing);

    session.dispose();
  });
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
