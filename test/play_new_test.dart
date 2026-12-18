import 'package:brain_arena/data/providers.dart';
import 'package:brain_arena/games/eye_ball/eye_engine.dart';
import 'package:brain_arena/games/light_dark/light_engine.dart';
import 'package:brain_arena/games/look_back/back_engine.dart';
import 'package:brain_arena/games/turned/turned_engine.dart';
import 'package:brain_arena/games/vowel_play/vowel_engine.dart';
import 'package:brain_arena/games/weigh_up/weigh_engine.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'play_support.dart';
import 'support.dart';

/// The newest games, each played through its real screen.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  setUpAll(loadFonts);

  testWidgets('Light and Dark', (tester) async {
    final app = await openGame(tester, 'light');
    final puzzle = LightPuzzle.generate(level, seedOf('light'));
    for (var i = 0; i < puzzle.givens.length; i++) {
      if (puzzle.givens[i] != 0) continue;
      await tapKey(tester, 'cell-$i');
      if (puzzle.solution[i] < 0) await tapKey(tester, 'cell-$i');
    }
    final r = await result(tester, app, 'Perfect balance');
    expect((r.won, r.metrics['hints']), (true, 0));
  });

  Future<void> waitFor(WidgetTester tester, Finder finder) async {
    for (var i = 0; i < 100 && finder.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(finder, findsOneWidget);
  }

  testWidgets('Look Back', (tester) async {
    final app = await openGame(tester, 'back');
    final game = BackGame(level, seedOf('back'));
    while (!game.isOver) {
      await waitFor(
        tester,
        find.bySemanticsLabel('Square ${game.place + 1}, ball'),
      );
      if (game.asking) {
        await tester.tap(find.text(game.isSame ? 'Same' : 'Other'));
        game.answer(game.isSame, 1);
        await tester.pump(const Duration(milliseconds: 460));
      } else {
        await tester.pump(const Duration(milliseconds: 1310));
      }
      game.advance();
    }
    final r = await result(tester, app, 'Never lost the thread');
    expect((r.won, r.metrics['correct']), (true, game.questions));
  });

  testWidgets('Look Back ends after three timeouts', (tester) async {
    final app = await openGame(tester, 'back');
    for (var i = 0; i < 200; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect((await result(tester, app, 'Lost the thread')).won, isFalse);
  });

  testWidgets('Weigh It Up', (tester) async {
    final app = await openGame(tester, 'weigh');
    final game = WeighGame(level, seedOf('weigh'));
    while (!game.isOver) {
      await tapKey(tester, game.leftIsHeavier ? 'left' : 'right');
      game
        ..answer(left: game.leftIsHeavier, timeLeft: 1)
        ..advance();
      await tester.pump(const Duration(milliseconds: 1100));
    }
    final r = await result(tester, app, 'Perfectly weighed');
    expect(r.metrics['correct'], WeighGame.rounds);
  });

  testWidgets('Turned or Flipped', (tester) async {
    final app = await openGame(tester, 'turned');
    final game = TurnedGame(level, seedOf('turned'));
    while (!game.isOver) {
      final flipped = game.round.flipped;
      await tester.tap(find.text(flipped ? 'Flipped' : 'Turned'));
      await tester.pump(const Duration(milliseconds: 50));
      expect(
        find.text(flipped ? 'It was flipped' : 'It was only turned'),
        findsOneWidget,
      );
      game
        ..answer(flipped: flipped, timeLeft: 1)
        ..advance();
      await tester.pump(const Duration(milliseconds: 1250));
    }
    final r = await result(tester, app, 'Every angle covered');
    expect(r.metrics['correct'], TurnedGame.rounds);
  });

  testWidgets('Vowel Play, with a slip taken back', (tester) async {
    final app = await openGame(tester, 'vowels');
    final game = VowelGame(level, seedOf('vowels'));
    await tapKey(tester, 'key-U');
    await tapKey(tester, 'key-Delete');
    while (!game.isOver) {
      for (final i in game.gaps) {
        await tapKey(tester, 'key-${game.word[i]}');
      }
      expect(find.text('Right'), findsOneWidget);
      game
        ..typed.addAll(game.gaps.map((i) => game.word[i]))
        ..judge(1)
        ..advance();
      await tester.pump(const Duration(milliseconds: 950));
    }
    final r = await result(tester, app, 'Word perfect');
    expect(r.metrics['words'], VowelGame.rounds);
  });

  testWidgets('Eye on the Ball', (tester) async {
    final app = await openGame(tester, 'eye');
    final game = EyeGame(level, seedOf('eye'));
    while (!game.isOver) {
      await waitFor(
        tester,
        find.text('Where are they? ${game.targets} to find'),
      );
      for (var i = 0; i < game.targets; i++) {
        await tapKey(tester, 'ball-$i');
        game.pick(i);
      }
      expect(find.text('All found'), findsOneWidget);
      game.advance();
      await tester.pump(const Duration(milliseconds: 1050));
    }
    final r = await result(tester, app, 'Never blinked');
    expect((r.won, r.metrics['misses']), (true, 0));
  });

  testWidgets('Dots and Boxes, to the last box', (tester) async {
    final app = await openGame(tester, 'boxes');
    bool shown(String text) => find.text(text).evaluate().isNotEmpty;
    while (true) {
      for (var i = 0; i < 400 && !shown('Your move') && !shown('Done'); i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 10)),
        );
        await tester.pump(const Duration(milliseconds: 100));
      }
      if (shown('Done')) break;
      final moves = {
        for (final s in app.read(savesProvider).value!)
          ...(s.state['moves'] as List).cast<int>(),
      };
      final line = [
        for (var i = 0; i < 38; i++) i,
      ].firstWhere((l) => !moves.contains(l));
      // The whole board takes touches, so aim at a place, not a widget.
      await tester.tapAt(tester.getCenter(find.byKey(ValueKey('line-$line'))));
      await settle(tester, 1);
    }
    await settle(tester, 4);
    final r = app.read(progressProvider).records.single;
    expect(r.gameId, 'boxes');
    expect(app.read(savesProvider).value, isEmpty);
  });
}
