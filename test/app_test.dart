import 'package:brain_arena/core/widgets.dart';
import 'package:brain_arena/data/database.dart';
import 'package:brain_arena/data/providers.dart';
import 'package:brain_arena/data/settings.dart';
import 'package:brain_arena/games/game_definition.dart';
import 'package:brain_arena/games/ricochet/board_view.dart';
import 'package:brain_arena/games/ricochet/ricochet_engine.dart';
import 'package:brain_arena/games/sudoku/sudoku_engine.dart';
import 'package:brain_arena/games/shell/game_run.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(loadFonts);

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await reveal(tester, finder);
    await tester.tap(finder);
    await settle(tester, 4);
  }

  testWidgets('a new player plays a shot, then lands on Today', (tester) async {
    final app = await pumpApp(tester, onboarded: false);
    expect(find.text('Where does the ball come out?'), findsOneWidget);
    await tester.tap(
      find.byKey(const ValueKey<Gate>((side: Heading.left, index: 0))),
    );
    await settle(tester, 8);
    expect(find.text('You read that well'), findsOneWidget);
    await tap(tester, find.text('Enter the arena'));
    await tap(tester, find.text("See today's circuit"));
    expect(find.text('Friday'), findsOneWidget);
    expect(app.read(settingsProvider).onboarded, isTrue);
  });

  testWidgets('a full game of Ricochet is played, scored and recorded', (
    tester,
  ) async {
    final app = await pumpApp(tester);
    await tap(tester, find.text('Courts'));
    await tap(tester, find.text('Ricochet'));
    await tap(tester, find.text('Play'));
    for (var shot = 1; shot <= 10; shot++) {
      expect(find.text('$shot/10'), findsOneWidget);
      final view = tester.widget<RicochetBoardView>(
        find.byType(RicochetBoardView),
      );
      view.onGate!(view.board.shot.exit);
      await settle(tester, 14);
    }
    expect(find.text('Ten out of ten'), findsOneWidget);
    expect(find.text('Triple ten'), findsNothing);
    await tap(tester, find.text('Done'));
    final progress = app.read(progressProvider);
    expect(progress.records.single.metrics['correct'], 10);
    expect(progress.xp, greaterThan(0));
    // Back on Courts, where it was left.
    expect(find.text('Ricochet'), findsOneWidget);
  });

  testWidgets('pausing hides the board, freezes time, and back resumes', (
    tester,
  ) async {
    await pumpApp(tester);
    await tap(tester, find.text('Courts'));
    await tap(tester, find.text('Ricochet'));
    await tap(tester, find.text('Play'));
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Time out'), findsOneWidget);
    expect(find.byType(RicochetBoardView), findsNothing);
    // Far beyond the shot clock.
    await tester.pump(const Duration(minutes: 5));
    await tap(tester, find.text('Resume'));
    expect(find.text('Where does it come out?'), findsOneWidget);
    expect(find.text('1/10'), findsOneWidget);
  });

  testWidgets('a Sudoku can be left, continued and solved', (tester) async {
    final puzzle = SudokuPuzzle.generate(Difficulty.easy, 1);
    final game = SudokuGame(puzzle);
    final blanks = [
      for (var i = 0; i < 81; i++)
        if (game.values[i] == 0) i,
    ];
    for (final i in blanks.skip(1)) {
      game.enter(i, puzzle.solution[i]);
    }
    final app = await pumpApp(
      tester,
      seed: (db) => db
          .into(db.savedGames)
          .insert(
            SavedGamesCompanion.insert(
              gameId: 'sudoku',
              difficulty: 0,
              seed: 1,
              elapsedMs: 61000,
              state: _json(game),
              updatedAt: testNow,
            ),
          ),
    );
    await tap(tester, find.text('Easy, 1:01 played'));
    await tap(tester, find.text('Continue Easy, 1:01'));
    final last = blanks.first;
    await tap(
      tester,
      find.bySemanticsLabel(
        'Row ${rowOf(last) + 1}, column ${colOf(last) + 1}, empty',
      ),
    );
    await tap(
      tester,
      find.bySemanticsLabel(RegExp('^${puzzle.solution[last]}, 1 left')),
    );
    await settle(tester);
    expect(find.text('Solved, all you'), findsOneWidget);
    await tap(tester, find.text('Done'));
    expect(app.read(savesProvider).value, isEmpty);
    expect(app.read(progressProvider).records, hasLength(1));
    expect(find.text('Unfinished'), findsNothing);
  });

  testWidgets('Math Sprint ends after sixty seconds of play', (tester) async {
    final app = await pumpApp(tester);
    await tap(tester, find.text('Courts'));
    await tap(tester, find.text('Math Sprint'));
    await tap(tester, find.text('Play'));
    await tester.pump(const Duration(seconds: 50));
    expect(find.text('Skip'), findsOneWidget);
    await tester.pump(const Duration(seconds: 12));
    await settle(tester);
    expect(find.text('Time'), findsOneWidget);
    await tap(tester, find.text('Done'));
    expect(app.read(progressProvider).records.single.won, isFalse);
  });

  testWidgets('Master explains its lock and cannot be started', (tester) async {
    await pumpApp(tester);
    await tap(tester, find.text('Courts'));
    await tap(tester, find.text('Sudoku'));
    await tap(tester, find.text('Master'));
    expect(find.text('Win a Hard game to open Master.'), findsOneWidget);
    final play = tester.widget<ArenaButton>(
      find.widgetWithText(ArenaButton, 'Play'),
    );
    expect(play.onTap, isNull);
  });

  testWidgets('erasing asks first', (tester) async {
    final app = await pumpApp(
      tester,
      seed: (db) => insertPlay(db, play('sudoku')),
    );
    await tap(tester, find.text('You'));
    await tap(tester, find.byIcon(Icons.settings_rounded));
    await tap(tester, find.text('Erase all progress'));
    await tap(tester, find.text('Keep it'));
    expect(app.read(progressProvider).records, hasLength(1));
    await tap(tester, find.text('Erase all progress'));
    await tap(tester, find.text('Erase all progress').last);
    expect(find.text('All progress erased'), findsOneWidget);
    await tester.binding.handlePopRoute();
    await settle(tester);
    expect(find.text('Your records start here'), findsOneWidget);
    expect(app.read(progressProvider).records, isEmpty);
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('the game clock carries scheduled work through a pause', (
    tester,
  ) async {
    final clock = GameClock()..start();
    var fired = false;
    clock.schedule(const Duration(seconds: 2), () => fired = true);
    await tester.pump(const Duration(seconds: 1));
    clock.stop();
    await tester.pump(const Duration(seconds: 10));
    expect((fired, clock.elapsed), (false, const Duration(seconds: 1)));
    clock.start();
    await tester.pump(const Duration(milliseconds: 900));
    expect(fired, isFalse);
    await tester.pump(const Duration(milliseconds: 200));
    expect(fired, isTrue);
    clock.dispose();
  });
}

String _json(SudokuGame g) {
  final j = g.toJson();
  return '{"givens":${j['givens']},"solution":${j['solution']},'
      '"values":${j['values']},"notes":${j['notes']},"hints":0}';
}
