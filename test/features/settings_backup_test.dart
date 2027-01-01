import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:iron_ascent/features/settings/settings_screen.dart';

import '../support/test_app.dart';

void main() {
  testWidgets('restore validates first and requires confirmation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1280, 1100);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    final session = await buildTestSession();
    await tester.pumpWidget(wrap(session, const SettingsScreen()));
    await tester.ensureVisible(find.text('RESTORE SAVE'));

    await tester.enterText(find.byType(TextField), 'not json');
    await tester.tap(find.text('RESTORE SAVE'));
    await tester.pump();
    expect(find.text('Save could not be read: invalid JSON'), findsOneWidget);

    final backup =
        jsonDecode(session.exportSaveBackup()!) as Map<String, dynamic>;
    (backup['player'] as Map<String, dynamic>)['xp'] = 35;
    await tester.enterText(find.byType(TextField), jsonEncode(backup));
    await tester.ensureVisible(find.text('RESTORE SAVE'));
    await tester.tap(find.text('RESTORE SAVE'));
    await tester.pumpAndSettle();

    expect(find.text('RESTORE SAVE?'), findsOneWidget);
    expect(session.player.xp, 0);
    await tester.tap(find.text('CANCEL'));
    await tester.pumpAndSettle();
    expect(session.player.xp, 0);

    await tester.ensureVisible(find.text('RESTORE SAVE'));
    await tester.tap(find.text('RESTORE SAVE'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'RESTORE'));
    await tester.pumpAndSettle();

    expect(session.player.xp, 35);
    expect(find.text('Save restored on this device.'), findsOneWidget);
    session.dispose();
  });
}
