import 'package:brain_arena/data/providers.dart';
import 'package:brain_arena/games/colour_clash/clash_engine.dart';
import 'package:brain_arena/games/cross_sums/sums_engine.dart';
import 'package:brain_arena/games/echo/echo_engine.dart';
import 'package:brain_arena/games/five_letters/five_engine.dart';
import 'package:brain_arena/games/four_in_a_row/four_engine.dart';
import 'package:brain_arena/games/long_number/digits_engine.dart';
import 'package:brain_arena/games/number_hunt/hunt_engine.dart';
import 'package:brain_arena/games/odd_one_out/odd_engine.dart';
import 'package:brain_arena/games/picture_cross/picture_engine.dart';
import 'package:brain_arena/games/pipeline/pipes_engine.dart';
import 'package:brain_arena/games/reversi/reversi_engine.dart';
import 'package:brain_arena/games/slide_puzzle/slide_engine.dart';
import 'package:brain_arena/games/target_number/target_engine.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'play_support.dart';
import 'support.dart';

/// The second half of the games, each played through its real screen.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(loadFonts);

  testWidgets('Picture Cross, by dragging and tapping', (tester) async {
    final app = await openGame(tester, 'picture');
    final picture = Picture.generate(level, seedOf('picture'));
    final side = picture.side;
    Offset at(int i) => tester.getCenter(find.byKey(ValueKey('cell-$i')));
    for (var y = 0; y < side; y++) {
      var x = 0;
      while (x < side) {
        if (!picture.cells[y * side + x]) {
          x++;
          continue;
        }
        var end = x;
        while (end + 1 < side && picture.cells[y * side + end + 1]) {
          end++;
        }
        if (end > x) {
          // In one quick move, so cells in between must not be missed.
          final finger = await tester.startGesture(at(y * side + x));
          await finger.moveTo(at(y * side + end));
          await finger.up();
        } else {
          await tester.tapAt(at(y * side + x));
        }
        await tester.pump(const Duration(milliseconds: 20));
        x = end + 1;
      }
    }
    final r = await result(tester, app, 'Picture perfect');
    expect((r.won, r.metrics['misses'], r.metrics['hints']), (true, 0, 0));
  });

  testWidgets('Picture Cross: crosses protect, and three slips end it', (
    tester,
  ) async {
    final app = await openGame(tester, 'picture');
    final picture = Picture.generate(level, seedOf('picture'));
    final blanks = [
      for (final (i, on) in picture.cells.indexed)
        if (!on) i,
    ];
    await tester.tap(find.text('Cross'));
    await tester.pump();
    await tapKey(tester, 'cell-${blanks[0]}');
    await tester.tap(find.text('Fill'));
    await tester.pump();
    await tapKey(tester, 'cell-${blanks[0]}');
    for (final b in blanks.skip(1).take(3)) {
      await tapKey(tester, 'cell-$b');
    }
    final r = await result(tester, app, 'Out of lives');
    expect((r.won, r.metrics['misses']), (false, 3));
  });

  testWidgets('Echo', (tester) async {
    final app = await openGame(tester, 'echo');
    final game = EchoGame(level, seedOf('echo'));
    var slipped = false;
    while (!game.isOver) {
      for (
        var i = 0;
        i < 80 && find.text('Your turn').evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      if (!slipped) {
        // One mistake replays the same run.
        slipped = true;
        final bad = (game.expected + 1) % game.pads;
        await tapKey(tester, 'cell-$bad');
        game.press(bad);
        expect(find.text('Not that one'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 1200));
        continue;
      }
      while (true) {
        final pad = game.expected;
        await tapKey(tester, 'cell-$pad');
        if (game.press(pad) == Repeat.complete) break;
      }
      if (!game.isOver) game.advance();
      await tester.pump(const Duration(milliseconds: 1200));
    }
    final r = await result(tester, app, 'Played it back');
    expect((r.won, r.metrics['longest']), (true, game.target));
  });

  testWidgets('Long Number', (tester) async {
    final app = await openGame(tester, 'digits');
    final game = DigitsGame(level, seedOf('digits'));
    while (!game.isOver) {
      for (
        var i = 0;
        i < 80 && find.text('What was it?').evaluate().isEmpty;
        i++
      ) {
        await tester.pump(const Duration(milliseconds: 200));
      }
      for (final d in game.answer.split('')) {
        await tester.tap(find.widgetWithText(Expanded, d).last);
        await tester.pump(const Duration(milliseconds: 20));
        game.press(int.parse(d));
      }
      expect(find.text('Right'), findsOneWidget);
      game.advance(success: true);
      await tester.pump(const Duration(milliseconds: 900));
    }
    final r = await result(tester, app, 'Total recall');
    expect((r.won, r.metrics['recalled']), (true, 10));
  });

  testWidgets('Make the Number', (tester) async {
    final app = await openGame(tester, 'target');
    final game = TargetGame(level, seedOf('target'));
    while (!game.isOver) {
      for (final step in game.round.solution) {
        final [a, sign, b, _, _] = step.split(' ');
        final i = game.tiles.indexOf(int.parse(a));
        final j = [
          for (var k = 0; k < game.tiles.length; k++) k,
        ].firstWhere((k) => k != i && game.tiles[k] == int.parse(b));
        final op = Op.values.firstWhere((o) => o.sign == sign);
        // The last result stays picked; only tap what is not.
        final picked = tester
            .getSemantics(find.byKey(ValueKey('tile-$i')))
            .flagsCollection
            .isSelected;
        if (!'$picked'.contains('isTrue')) await tapKey(tester, 'tile-$i');
        await tapKey(tester, 'op-${op.name}');
        await tapKey(tester, 'tile-$j');
        game.join(i, j, op);
      }
      expect(find.text('Got it'), findsOneWidget);
      game
        ..solve(1)
        ..advance();
      await tester.pump(const Duration(milliseconds: 1100));
    }
    final r = await result(tester, app, 'Every target hit');
    expect(r.metrics['solved'], 5);
  });

  testWidgets('Make the Number: skipping shows a solution and costs a life', (
    tester,
  ) async {
    final app = await openGame(tester, 'target');
    for (var i = 0; i < 3; i++) {
      await tester.tap(find.text('Skip'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('One way there'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    }
    expect((await result(tester, app, 'Off target')).won, isFalse);
  });

  testWidgets('Cross Sums', (tester) async {
    final app = await openGame(tester, 'sums');
    final puzzle = SumsPuzzle.generate(level, seedOf('sums'));
    for (final (i, keep) in puzzle.keep.indexed) {
      if (keep) continue;
      final n = puzzle.side;
      await tapKey(tester, 'cell-${i ~/ n * (n + 1) + i % n}');
    }
    final r = await result(tester, app, 'It all adds up');
    expect((r.won, r.metrics['hints']), (true, 0));
  });

  testWidgets('Slide Puzzle moves, saves and resumes', (tester) async {
    final app = await openGame(tester, 'slide');
    final game = SlideGame(level, seedOf('slide'));
    final side = game.side;
    final place = game.gap % side > 0 ? game.gap - 1 : game.gap + 1;
    final tile = game.tiles[place];
    await tapKey(tester, 'slide-$tile');
    expect(find.text('1'), findsWidgets);
    await settle(tester, 2);
    expect(app.read(savesProvider).value!.single.state['moves'], 1);
    await tester.tap(find.bySemanticsLabel('Pause'));
    await settle(tester, 2);
    await tester.tap(find.text('Leave'));
    await settle(tester, 4);
    final saved = SlideGame.fromJson(
      app.read(savesProvider).value!.single.state,
    );
    expect(saved.tiles.indexOf(tile), game.gap);
  });

  testWidgets('Pipeline', (tester) async {
    final app = await openGame(tester, 'pipes');
    final game = PipesGame.deal(level, seedOf('pipes'));
    final answer = _solvePipes(game);
    for (var i = 0; i < answer.length; i++) {
      while (game.pipes[i] != answer[i]) {
        await tapKey(tester, 'cell-$i');
        game.turn(i);
      }
    }
    expect(game.solved, isTrue);
    final r = await result(tester, app, 'Not a drop wasted');
    expect((r.won, r.performance), (true, 1.0));
  });

  testWidgets('Five Letters', (tester) async {
    final app = await openGame(tester, 'five');
    final answer = FiveGame(level, seedOf('five')).answer;
    Future<void> guess(String w) async {
      for (final l in w.split('')) {
        await tapKey(tester, 'key-$l');
      }
      await tapKey(tester, 'key-Enter');
    }

    await guess('AB');
    expect(find.text('Five letters, please'), findsOneWidget);
    await tapKey(tester, 'key-Delete');
    await tapKey(tester, 'key-Delete');
    await guess('QZXJV');
    expect(find.text('1/6'), findsOneWidget);
    await guess(answer);
    final r = await result(tester, app, 'Mind reader');
    expect((r.won, r.metrics['guesses']), (true, 2));
  });

  testWidgets('Odd One Out', (tester) async {
    final app = await openGame(tester, 'odd');
    final game = OddGame(level, seedOf('odd'));
    while (!game.isOver) {
      await tester.tap(find.bySemanticsLabel(game.round.odd));
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('The rest: ${game.round.theme}'), findsOneWidget);
      game
        ..answer(game.round.odd, 1)
        ..advance();
      await tester.pump(const Duration(seconds: 1));
    }
    final r = await result(tester, app, 'Never fooled');
    expect(r.metrics['correct'], 12);
  });

  testWidgets('Colour Clash', (tester) async {
    final app = await openGame(tester, 'clash');
    final game = ClashGame(level, seedOf('clash'));
    for (var i = 0; i < 40; i++) {
      final hue = game.card.answer.name;
      await tester.tap(
        find.bySemanticsLabel(hue[0].toUpperCase() + hue.substring(1)),
      );
      await tester.pump(const Duration(milliseconds: 40));
      game.answer(game.card.answer);
    }
    await tester.pump(const Duration(seconds: 46));
    final r = await result(tester, app, 'Perfectly clear');
    expect((r.won, r.metrics['combo'], r.score), (true, 40, game.score));
  });

  testWidgets('Number Hunt', (tester) async {
    final app = await openGame(tester, 'hunt');
    final game = HuntGame(level, seedOf('hunt'));
    while (!game.done) {
      final at = game.numbers.indexOf(game.next);
      await tapKey(tester, 'cell-$at');
      game.touch(at);
    }
    final r = await result(tester, app, 'Eagle-eyed');
    expect((r.won, r.metrics['wrong']), (true, 0));
  });

  testWidgets('Number Hunt ends when time does', (tester) async {
    final app = await openGame(tester, 'hunt');
    await tester.pump(const Duration(seconds: 71));
    expect((await result(tester, app, 'Out of time')).won, isFalse);
  });

  /// The opponent thinks on another isolate, in real time.
  Future<void> until(WidgetTester tester, bool Function() ready) async {
    for (var i = 0; i < 400 && !ready(); i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 10)),
      );
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(ready(), isTrue);
  }

  bool shown(String text) => find.text(text).evaluate().isNotEmpty;

  testWidgets('Four in a Row, with a move taken back', (tester) async {
    final app = await openGame(tester, 'four');
    var turns = 0;
    while (true) {
      await until(
        tester,
        () => shown('Your move') || shown('Play again') || shown('Done'),
      );
      if (!shown('Your move')) break;
      final moves = [
        for (final s in app.read(savesProvider).value!)
          ...(s.state['moves'] as List).cast<int>(),
      ];
      if (turns++ == 1) {
        await tester.tap(find.text('Take back, 2'));
        await settle(tester, 2);
        expect(find.text('Take back, 1'), findsOneWidget);
        expect(app.read(savesProvider).value!.single.state['moves'], isEmpty);
        continue;
      }
      final open = [
        for (var c = 0; c < 7; c++)
          if (FourBoard.replay(moves).canDrop(c)) c,
      ];
      await tapKey(tester, 'cell-${open[turns % open.length]}');
      await settle(tester, 1);
    }
    await settle(tester, 4);
    final r = app.read(progressProvider).records.single;
    expect((r.gameId, r.metrics['moves']! >= 7), ('four', true));
  });

  testWidgets('Reversi, to the last disc', (tester) async {
    final app = await openGame(tester, 'reversi');
    while (true) {
      await until(
        tester,
        () =>
            shown('Your move') ||
            shown('They cannot move. Yours again') ||
            shown('Done'),
      );
      if (shown('Done')) break;
      final moves = [
        for (final s in app.read(savesProvider).value!)
          ...(s.state['moves'] as List).cast<int>(),
      ];
      final game = ReversiGame(moves);
      expect(game.yourTurn, isTrue);
      await tapKey(tester, 'cell-${game.board.moves(1).first}');
      await settle(tester, 1);
    }
    await settle(tester, 4);
    final r = app.read(progressProvider).records.single;
    expect((r.gameId, r.metrics['discs']! >= 0), ('reversi', true));
  });
}

/// Finds how each pipe must lie, by trying every turn and backing out.
List<int> _solvePipes(PipesGame g) {
  final out = List.of(g.pipes);
  final n = out.length;
  bool fits(int i) {
    for (final d in const [0, 3]) {
      final at = g.neighbour(i, d);
      final open = out[i] & 1 << d != 0;
      if (at == null ? open : open != (out[at] & 1 << (d + 2) % 4 != 0)) {
        return false;
      }
    }
    for (final d in const [1, 2]) {
      if (g.neighbour(i, d) == null && out[i] & 1 << d != 0) return false;
    }
    return true;
  }

  bool whole() {
    final seen = {0};
    final queue = [0];
    while (queue.isNotEmpty) {
      final at = queue.removeLast();
      for (var d = 0; d < 4; d++) {
        if (out[at] & 1 << d == 0) continue;
        final next = g.neighbour(at, d)!;
        if (seen.add(next)) queue.add(next);
      }
    }
    return seen.length == n;
  }

  bool place(int i) {
    if (i == n) return whole();
    final tried = <int>{};
    var pipe = g.pipes[i];
    while (tried.add(pipe)) {
      out[i] = pipe;
      if (fits(i) && place(i + 1)) return true;
      pipe = turned(pipe);
    }
    return false;
  }

  if (!place(0)) throw StateError('No solution');
  return out;
}
