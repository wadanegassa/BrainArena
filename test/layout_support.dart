import 'dart:io';
import 'dart:ui' as ui;

import 'package:brain_arena/app.dart';
import 'package:brain_arena/data/database.dart';
import 'package:brain_arena/games/game_definition.dart';
import 'package:brain_arena/games/registry.dart';
import 'package:brain_arena/games/ricochet/board_view.dart';
import 'package:brain_arena/progress/daily.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

/// Opens every screen on awkward devices; any overflow fails the test.
/// Each device has its own test file, so that they run side by side.
/// Run with `SHOTS=folder` to also write a PNG of each.
final _shots = Platform.environment['SHOTS'];

Future<void> seedPlays(ArenaDatabase db) async {
  final ids = [for (final g in games) g.id];
  // Opens Master everywhere.
  for (final id in ids) {
    await insertPlay(
      db,
      play(id, day: '2026-10-02', difficulty: Difficulty.hard, score: 900),
    );
  }
  final today = play('x').day;
  for (var i = 0; i < 46; i++) {
    final day = today.plus(-(i * i) ~/ 28);
    await insertPlay(
      db,
      play(
        ids[i * 7 % ids.length],
        day: day.iso,
        difficulty: Difficulty.values[(i ~/ 3) % 4],
        score: 400 + i * 137 % 2100,
        performance: 0.3 + (i * 7 % 10) / 14,
        won: i % 5 != 0,
        xp: 45,
      ),
    );
  }
  await insertPlay(
    db,
    play(
      DailyCircuit.forDay(today, ids).gameIds.last,
      score: 1240,
      daily: true,
      performance: 0.9,
    ),
  );
}

final _devices = {
  'phone': (const Size(393, 852), 1.0, ThemeMode.light),
  'phone-dark': (const Size(393, 852), 1.0, ThemeMode.dark),
  'small-large-text': (const Size(320, 568), 1.6, ThemeMode.light),
  'tablet': (const Size(1180, 820), 1.0, ThemeMode.dark),
};

void layoutTests(String device) {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(loadFonts);
  final (size, scale, theme) = _devices[device]!;

  Future<void> shot(WidgetTester tester, String name) async {
    expect(tester.takeException(), isNull, reason: '$device $name');
    if (_shots == null) return;
    final boundary = tester.renderObject<RenderRepaintBoundary>(
      find.byType(RepaintBoundary).first,
    );
    await tester.runAsync(() async {
      final image = await boundary.toImage(pixelRatio: 1.5);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File(
        '$_shots/$device-$name.png',
      ).writeAsBytes(bytes!.buffer.asUint8List());
    });
  }

  testWidgets('$device: app screens', (tester) async {
    final app = await pumpApp(
      tester,
      size: size,
      textScale: scale,
      theme: theme,
      seed: seedPlays,
    );
    final router = app.read(routerProvider);
    for (final (name, path) in [
      ('today', '/'),
      ('courts', '/courts'),
      ('you', '/you'),
      ('history', '/history'),
      ('settings', '/settings'),
      ('lobby', '/play/sprint'),
    ]) {
      router.go(path);
      await settle(tester, 8);
      await shot(tester, name);
      if (path == '/courts') {
        for (var page = 2; page <= 3; page++) {
          await tester.drag(
            find.byType(Scrollable).hitTestable().first,
            Offset(0, -size.height * 0.7),
          );
          await settle(tester, 4);
          await shot(tester, 'courts$page');
        }
      }
      if (path == '/you') {
        for (var page = 2; page <= 3; page++) {
          await tester.drag(
            find.byType(Scrollable).hitTestable().first,
            Offset(0, -size.height * 0.7),
          );
          await settle(tester, 4);
          await shot(tester, 'you$page');
        }
      }
    }
  });

  for (final game in games) {
    testWidgets('$device: ${game.id}', (tester) async {
      final app = await pumpApp(
        tester,
        size: size,
        textScale: scale,
        theme: theme,
        seed: seedPlays,
      );
      app.read(routerProvider).go('/play/${game.id}');
      await settle(tester);
      await shot(tester, '${game.id}-lobby');
      // Master has the largest boards.
      for (final level in [Difficulty.medium, Difficulty.master]) {
        if (level == Difficulty.medium && device != 'phone') continue;
        await tester.tap(find.text(level.label));
        await settle(tester, 2);
        await tester.tap(find.text('Play'));
        await waitForBoard(tester);
        await settle(tester, game.id == 'recall' ? 3 : 5);
        await shot(tester, '${game.id}-${level.name}');
        final hint = find.text('Hint');
        if (hint.evaluate().isNotEmpty) {
          await tester.tap(hint);
          await settle(tester, 2);
          await shot(tester, '${game.id}-${level.name}-hint');
        }
        if (game.id == 'ricochet' && level == Difficulty.medium) {
          for (var i = 0; i < 10; i++) {
            final view = tester.widget<RicochetBoardView>(
              find.byType(RicochetBoardView),
            );
            view.onGate!(view.board.shot.exit);
            await settle(tester, 14);
          }
          await shot(tester, 'result');
          app.read(routerProvider).go('/');
          await settle(tester, 4);
        } else {
          await tester.tap(find.bySemanticsLabel('Pause'));
          await settle(tester, 3);
          await shot(tester, 'pause');
          await tester.tap(find.text('Leave'));
          await settle(tester, 4);
        }
        app.read(routerProvider).go('/play/${game.id}');
        await settle(tester);
        if (find.text('New game').evaluate().isNotEmpty) {
          await shot(tester, '${game.id}-continue');
          break;
        }
      }
    });
  }

  testWidgets('$device: first run', (tester) async {
    await pumpApp(
      tester,
      size: size,
      textScale: scale,
      theme: theme,
      onboarded: false,
    );
    await shot(tester, 'welcome');
    await reveal(tester, find.text('Skip'));
    await tester.tap(find.text('Skip'));
    await settle(tester, 4);
    await shot(tester, 'welcome-name');
    await reveal(tester, find.text("See today's circuit"));
    await tester.tap(find.text("See today's circuit"));
    await settle(tester, 4);
    app(tester).go('/you');
    await settle(tester, 4);
    await shot(tester, 'you-empty');
  });
}

dynamic app(WidgetTester tester) =>
    (tester.widget(find.byType(MaterialApp)) as MaterialApp).routerConfig;
