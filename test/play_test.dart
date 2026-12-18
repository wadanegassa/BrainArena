import 'package:brain_arena/data/providers.dart';
import 'package:brain_arena/games/block_puzzle/blocks_engine.dart';
import 'package:brain_arena/games/chess_puzzles/chess_engine.dart';
import 'package:brain_arena/games/chess_puzzles/chess_puzzles.dart';
import 'package:brain_arena/games/first_touch/touch_engine.dart';
import 'package:brain_arena/games/game_definition.dart';
import 'package:brain_arena/games/memory_match/match_engine.dart';
import 'package:brain_arena/games/minesweeper/mines_engine.dart';
import 'package:brain_arena/games/registry.dart';
import 'package:brain_arena/games/sequence_master/sequence_engine.dart';
import 'package:brain_arena/games/spot_difference/difference_engine.dart';
import 'package:brain_arena/games/words/rally_engine.dart';
import 'package:brain_arena/games/words/search_engine.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'play_support.dart';
import 'support.dart';

/// Plays each game through its real screen, from the lobby to a stored
/// result. Circuit games have a known seed, so the test knows the answers.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(loadFonts);

  testWidgets('Memory Match', (tester) async {
    final app = await openGame(tester, 'pairs');
    final cards = MatchGame(level, seedOf('pairs')).cards;
    for (var a = 0; a < cards.length; a++) {
      final b = cards.indexOf(cards[a], a + 1);
      if (b < 0) continue;
      await tapKey(tester, 'card-$a');
      await tapKey(tester, 'card-$b');
    }
    final r = await result(tester, app, 'Nothing forgotten');
    expect((r.won, r.performance, r.metrics['streak']), (true, 1.0, 8));
  });

  testWidgets('Memory Match turns missed cards back', (tester) async {
    await openGame(tester, 'pairs');
    final cards = MatchGame(level, seedOf('pairs')).cards;
    final b = cards.indexWhere((c) => c != cards[0]);
    await tapKey(tester, 'card-0');
    await tapKey(tester, 'card-$b');
    expect(find.bySemanticsLabel(RegExp('face down')), findsNWidgets(14));
    await settle(tester, 6);
    expect(find.bySemanticsLabel(RegExp('face down')), findsNWidgets(16));
    expect(find.text('19'), findsOneWidget);
  });

  testWidgets('Sequence Master', (tester) async {
    final app = await openGame(tester, 'sequence');
    final game = SequenceGame(level, seedOf('sequence'));
    while (!game.isOver) {
      await tester.tap(find.bySemanticsLabel('${game.round.answer}'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text(game.round.rule), findsOneWidget);
      game
        ..answer(game.round.answer, 1)
        ..advance();
      await settle(tester, 6);
    }
    final r = await result(tester, app, 'Every rule read');
    expect(r.metrics['correct'], 10);
  });

  testWidgets('Sequence Master ends on the third timeout', (tester) async {
    final app = await openGame(tester, 'sequence');
    for (var i = 0; i < 3; i++) {
      await tester.pump(const Duration(seconds: 36));
      await tester.pump(const Duration(seconds: 3));
    }
    final r = await result(tester, app, 'Out of misses');
    expect(r.won, isFalse);
  });

  testWidgets('Spot the Difference', (tester) async {
    final app = await openGame(tester, 'difference');
    final game = DifferenceGame(level, seedOf('difference'));
    while (!game.isOver) {
      for (final (i, patch) in game.scene.changed.toList().indexed) {
        // Either court will do.
        await tapKey(tester, '${i.isEven ? 'First' : 'Second'} court-$patch');
        game.tap(patch, 1);
      }
      game.advance();
      await settle(tester, 6);
    }
    final r = await result(tester, app, 'Nothing gets past you');
    expect((r.performance, r.metrics['spotted']), (1.0, 15));
  });

  testWidgets('First Touch', (tester) async {
    final app = await openGame(tester, 'touch');
    final game = TouchGame(level, seedOf('touch'));
    for (var step = 0; !game.isOver && step < 4000; step++) {
      await tester.pump(const Duration(milliseconds: 20));
      if (find.bySemanticsLabel(RegExp(r'^\w+ ball$')).evaluate().isEmpty) {
        continue;
      }
      if (game.serve.targets.isEmpty) {
        // Hold still until the balls are gone.
        await tester.pump(game.serve.visible);
        await tester.pump(const Duration(milliseconds: 140));
      } else {
        await tester.tap(
          find.byKey(ValueKey('spot-${game.serve.targets.single}')),
        );
        await tester.pump(const Duration(milliseconds: 140));
      }
      game.advance();
    }
    final r = await result(tester, app, 'Not one fault');
    expect((r.won, r.metrics['correct']), (true, 30));
    expect(r.metrics['reaction'], lessThan(100));
  });

  testWidgets('Word Rally', (tester) async {
    final app = await openGame(tester, 'rally');
    final game = RallyGame(level, seedOf('rally'));
    for (final w in game.words) {
      final used = <int>{};
      for (final letter in w.word.split('')) {
        final i = [
          for (var i = 0; i < w.letters.length; i++) i,
        ].firstWhere((i) => !used.contains(i) && w.letters[i] == letter);
        used.add(i);
        await tapKey(tester, 'letter-$i');
      }
      await settle(tester, 4);
    }
    final r = await result(tester, app, 'Word perfect');
    expect(r.metrics['words'], 10);
  });

  testWidgets('Word Search, by dragging and by tapping the ends', (
    tester,
  ) async {
    final app = await openGame(tester, 'search');
    final search = WordSearch.generate(level, seedOf('search'));
    final box = tester.getRect(find.byKey(const ValueKey('letters')));
    final t = box.width / search.side;
    Offset at(int cell) =>
        box.topLeft +
        Offset((cell % search.side + 0.5) * t, (cell ~/ search.side + 0.5) * t);
    for (final (i, run) in search.places.indexed) {
      if (i.isEven) {
        final finger = await tester.startGesture(at(run.first));
        await finger.moveTo(at(run[run.length ~/ 2]));
        await finger.moveTo(at(run.last));
        await finger.up();
      } else {
        await tester.tapAt(at(run.last));
        await tester.pump();
        await tester.tapAt(at(run.first));
      }
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('${i + 1}/${search.words.length}'), findsOneWidget);
    }
    final r = await result(tester, app, 'Every word found');
    expect(r.metrics['words'], 8);
  });

  testWidgets('Minesweeper, with hints alone', (tester) async {
    final app = await openGame(tester, 'mines');
    final game = MinesGame(MineField.generate(level, seedOf('mines')));
    var hints = 0;
    while (!game.cleared) {
      final proof = game.hint()!;
      await tester.tap(find.text('Hint'));
      await settle(tester, 1);
      expect(find.text(proof.text), findsOneWidget);
      await tester.tap(find.text(proof.safe.isEmpty ? 'Flag it' : 'Open it'));
      await tester.pump(const Duration(milliseconds: 250));
      game.take(proof);
      hints++;
    }
    final r = await result(tester, app, 'Not a scratch');
    expect((r.won, r.metrics['hints'], r.metrics['hit']), (true, hints, 0));
  });

  testWidgets('Minesweeper ends on the third mine', (tester) async {
    final app = await openGame(tester, 'mines');
    final field = MineField.generate(level, seedOf('mines'));
    for (final mine in field.mines.take(3)) {
      await tester.tap(
        find.bySemanticsLabel(
          RegExp(
            '^Row ${mine ~/ field.columns + 1}, '
            'column ${mine % field.columns + 1},',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    final r = await result(tester, app, 'Third mine');
    expect(r.won, isFalse);
  });

  testWidgets('Logic Grid', (tester) async {
    final app = await openGame(tester, 'grid');
    for (var i = 0; i < 8; i++) {
      await tester.tap(find.bySemanticsLabel('Hint'));
      await tester.pump(const Duration(milliseconds: 250));
    }
    final r = await result(tester, app, 'All matched');
    expect(r.metrics['hints'], 8);
  });

  testWidgets('Chess Puzzles', (tester) async {
    final app = await openGame(tester, 'chess');
    Future<void> play(ChessMove m) async {
      await tapKey(tester, 'square-${squareName(m.from)}');
      await tapKey(tester, 'square-${squareName(m.to)}');
    }

    final tasks = chessTasks(level, seedOf('chess'));
    for (final (i, task) in tasks.indexed) {
      var p = ChessPosition.parse(task.fen);
      if (i == 0) {
        // A legal move that does not mate is taken back and costs a life.
        final bad = p.legalMoves.firstWhere((m) => !p.forcesMate(m, 1));
        await play(bad);
        expect(find.text('That lets the king off'), findsOneWidget);
        await settle(tester, 6);
      }
      for (var left = task.moves; left > 0; left--) {
        expect(find.textContaining('mate in $left'), findsOneWidget);
        final key = p.keys(left).first;
        await play(key);
        p = p.play(key);
        if (left > 1) {
          p = p.play(p.toughestReply()!);
          await settle(tester, 4);
        }
      }
      expect(find.text('Checkmate'), findsOneWidget);
      await settle(tester, 6);
    }
    final r = await result(tester, app, 'Checkmate');
    expect((r.metrics['solved'], r.metrics['clean']), (5, 4));
  });

  testWidgets('Block Puzzle, by dragging', (tester) async {
    final app = await openGame(tester, 'blocks');
    final game = BlocksGame(level, seedOf('blocks'));
    final board = tester.getRect(
      find.byWidgetPredicate(
        (w) => w is GestureDetector && w.onTapUp != null && w.key is GlobalKey,
      ),
    );
    final cell = board.width / BlocksGame.side;
    var steps = 0;
    while (!game.won && !game.isStuck) {
      final slot = game.hand.indexWhere(
        (p) => p != null && game.hasRoomFor(game.hand.indexOf(p)),
      );
      final piece = game.hand[slot]!;
      final at = [
        for (var i = 0; i < 64; i++)
          if (game.fits(slot, i % 8, i ~/ 8)) (i % 8, i ~/ 8),
      ].first;
      if (steps++ < 12) {
        final finger = await tester.startGesture(
          tester.getCenter(
            find
                .byType(Draggable<int>)
                .at(game.hand.take(slot).nonNulls.length),
          ),
        );
        await finger.moveBy(const Offset(0, -30));
        await tester.pump();
        // The piece floats above the finger.
        await finger.moveTo(
          board.topLeft +
              Offset(
                (at.$1 + piece.width / 2) * cell,
                (at.$2 + piece.height) * cell + 56,
              ),
        );
        await tester.pump();
        await finger.up();
        await tester.pump(const Duration(milliseconds: 50));
      } else {
        // The rest by tapping: the piece, then a square it should cover.
        await tester.tap(
          find.byType(Draggable<int>).at(game.hand.take(slot).nonNulls.length),
        );
        await tester.pump();
        final (dx, dy) = piece.spots[piece.spots.length ~/ 2];
        final before = List.of(game.cells);
        await tester.tapAt(
          board.topLeft +
              Offset((at.$1 + dx + 0.5) * cell, (at.$2 + dy + 0.5) * cell),
        );
        await tester.pump(const Duration(milliseconds: 50));
        expect(before, game.cells);
        break;
      }
      game.place(slot, at.$1, at.$2);
      expect(
        find.text('${game.lines}/${game.target}'),
        findsOneWidget,
        reason: 'after piece $steps',
      );
      expect(
        find.text(formatScore(game.score)),
        findsWidgets,
        reason: 'score after piece $steps',
      );
    }
    expect(steps, greaterThan(6));
    await tester.tap(find.bySemanticsLabel('Pause'));
    await settle(tester, 3);
    expect(app.read(savesProvider).value!.single.gameId, 'blocks');
  });

  testWidgets('Number Merge, by swiping and by arrow keys', (tester) async {
    final app = await openGame(tester, 'merge');
    Iterable<int> moves() =>
        app.read(savesProvider).value!.map((s) => s.state['moves'] as int);
    for (var i = 0; i < 4; i++) {
      await tester.drag(
        find.byType(AspectRatio).first,
        [const Offset(-90, 8), const Offset(0, 90)][i % 2],
      );
      await settle(tester, 1);
    }
    for (var i = 0; i < 4; i++) {
      await tester.sendKeyEvent(
        [LogicalKeyboardKey.arrowRight, LogicalKeyboardKey.arrowUp][i % 2],
      );
      await settle(tester, 1);
    }
    await settle(tester, 2);
    final made = moves().single;
    expect(made, greaterThanOrEqualTo(5));
    await tester.tap(find.text('Take back, 3'));
    await settle(tester, 2);
    expect(find.text('Take back, 2'), findsOneWidget);

    // Keep going until the board is full or won, whichever comes.
    const keys = [
      LogicalKeyboardKey.arrowLeft,
      LogicalKeyboardKey.arrowDown,
      LogicalKeyboardKey.arrowRight,
      LogicalKeyboardKey.arrowUp,
    ];
    for (var i = 0; i < 4000; i++) {
      if (find.text('Play again').evaluate().isNotEmpty ||
          find.textContaining('Next: ').evaluate().isNotEmpty) {
        break;
      }
      if (find.text('Finish').evaluate().isNotEmpty) {
        await tester.tap(find.text('Finish'));
        await settle(tester, 4);
        continue;
      }
      await tester.sendKeyEvent(keys[i % 4]);
      await tester.pump(const Duration(milliseconds: 16));
    }
    await settle(tester, 8);
    final r = app.read(progressProvider).records.single;
    expect(r.gameId, 'merge');
    expect(r.metrics['tile'], greaterThanOrEqualTo(16));
  });

  testWidgets('the Courts page filters by skill', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Courts'));
    await settle(tester, 3);
    await tester.tap(find.bySemanticsLabel('Words'));
    await settle(tester, 2);
    for (final g in games) {
      expect(
        find.text(g.name),
        g.category == GameCategory.words ? findsOneWidget : findsNothing,
      );
    }
    await tester.tap(find.bySemanticsLabel('All'));
    await settle(tester, 2);
    expect(find.text('Sudoku'), findsOneWidget);
  });
}

String formatScore(int n) =>
    n.toString().replaceAllMapped(RegExp(r'(?<=\d)(?=(\d{3})+$)'), (_) => ',');
