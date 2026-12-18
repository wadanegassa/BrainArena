import 'package:brain_arena/app.dart';
import 'package:brain_arena/data/providers.dart';
import 'package:brain_arena/games/game_definition.dart';
import 'package:brain_arena/progress/daily.dart';
import 'package:brain_arena/progress/play_record.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// Circuit games have a known seed, so a test knows the answers.
final today = Day.of(testNow);
const level = Difficulty.medium; // A Friday.
int seedOf(String id) => DailyCircuit.seedFor(today, id);

Future<ProviderContainer> openGame(WidgetTester tester, String id) async {
  final app = await pumpApp(tester);
  // Nothing on the game screen itself listens to these.
  app
    ..listen(progressProvider, (_, _) {})
    ..listen(savesProvider, (_, _) {});
  app.read(routerProvider).go('/play/$id?day=${today.iso}');
  await settle(tester, 4);
  await tester.tap(find.text('Play'));
  await waitForBoard(tester);
  await settle(tester, 2);
  return app;
}

Future<PlayRecord> result(
  WidgetTester tester,
  ProviderContainer app,
  String headline,
) async {
  await settle(tester, 10);
  expect(find.text(headline), findsOneWidget);
  expect(tester.takeException(), isNull);
  final record = app.read(progressProvider).records.single;
  expect(record.dailyDay, today);
  expect(app.read(savesProvider).value, isEmpty);
  return record;
}

Future<void> tapKey(WidgetTester tester, String key) async {
  await tester.tap(find.byKey(ValueKey(key)));
  await tester.pump(const Duration(milliseconds: 60));
}
