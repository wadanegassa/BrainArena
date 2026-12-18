import 'dart:convert';
import 'dart:math';

import 'package:brain_arena/games/colour_clash/clash_engine.dart';
import 'package:brain_arena/games/cross_sums/sums_engine.dart';
import 'package:brain_arena/games/echo/echo_engine.dart';
import 'package:brain_arena/games/five_letters/five_engine.dart';
import 'package:brain_arena/games/four_in_a_row/four_engine.dart';
import 'package:brain_arena/games/game_definition.dart';
import 'package:brain_arena/games/long_number/digits_engine.dart';
import 'package:brain_arena/games/number_hunt/hunt_engine.dart';
import 'package:brain_arena/games/odd_one_out/odd_engine.dart';
import 'package:brain_arena/games/picture_cross/picture_engine.dart';
import 'package:brain_arena/games/pipeline/pipes_engine.dart';
import 'package:brain_arena/games/reversi/reversi_engine.dart';
import 'package:brain_arena/games/slide_puzzle/slide_engine.dart';
import 'package:brain_arena/games/target_number/target_engine.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> roundTrip(Map<String, dynamic> j) =>
    jsonDecode(jsonEncode(j)) as Map<String, dynamic>;

void main() {
  group('Picture Cross', () {
    test('a clue proves what it must and no more', () {
      const o = null;
      expect(solveLine([3], [o, o, o, o, o]), [o, o, true, o, o]);
      expect(solveLine([2, 2], [o, o, o, o, o]), [
        true, true, false, true, true, //
      ]);
      expect(solveLine([1], [true, o, o]), [true, false, false]);
      expect(solveLine([3], [o, false, o]), isNull);
    });

    test('every picture falls to logic, and hints are never wrong', () {
      for (final d in Difficulty.values) {
        for (var seed = 0; seed < 12; seed++) {
          final g = PictureGame(Picture.generate(d, seed));
          final empty = List<bool?>.filled(g.marks.length, null);
          expect(g.picture.deduce(empty), g.picture.cells);
          expect(g.picture.isInteresting, isTrue);
          while (!g.solved) {
            expect(g.picture.cells[g.hint()!], isTrue);
          }
          expect(g.hint(), isNull);
        }
      }
    });

    test('a wrong fill costs a life and turns into a cross', () {
      final g = PictureGame(Picture.generate(Difficulty.easy, 1));
      final blank = g.picture.cells.indexOf(false);
      expect(g.fill(blank), isFalse);
      expect((g.misses, g.marks[blank]), (1, false));
      final copy = PictureGame.fromJson(roundTrip(g.toJson()));
      expect(copy.marks, g.marks);
      expect(copy.misses, 1);
    });
  });

  test('Echo grows, forgives twice, and reverses on Master', () {
    for (final d in Difficulty.values) {
      final g = EchoGame(d, 3);
      expect(g.expected, d == Difficulty.master ? g.tune.last : g.tune.first);
      final length = g.tune.length;
      expect(g.press((g.expected + 1) % g.pads), Repeat.miss);
      expect((g.misses, g.tune.length), (1, length));
      while (!g.isOver) {
        while (g.press(g.expected) != Repeat.complete) {}
        if (!g.isOver) g.advance();
      }
      expect((g.won, g.longest), (true, g.target));
    }
  });

  test('Long Number adapts, and reverses from Hard up', () {
    for (final d in Difficulty.values) {
      final g = DigitsGame(d, 5);
      final first = g.shown.length;
      expect(g.answer == g.shown, d.index < 2);
      for (final c in g.answer.split('')) {
        g.press(int.parse(c));
      }
      g.advance(success: true);
      expect(g.shown, hasLength(first + 1));
      for (var i = 0; i < first; i++) {
        expect(g.press((int.parse(g.answer[i]) + 1) % 10), isNull);
      }
      expect(g.press(0), isFalse);
      g.advance(success: false);
      expect(g.shown, hasLength(first));
      expect((g.recalled, g.misses), (1, 1));
    }
  });

  test('Make the Number: the shown solution works on the dealt tiles', () {
    for (final d in Difficulty.values) {
      for (var seed = 0; seed < 60; seed++) {
        final g = TargetGame(d, seed);
        expect(g.reached, isFalse);
        for (final step in g.round.solution) {
          final [a, sign, b, _, r] = step.split(' ');
          final i = g.tiles.indexOf(int.parse(a));
          final j = [
            for (var k = 0; k < g.tiles.length; k++) k,
          ].firstWhere((k) => k != i && g.tiles[k] == int.parse(b));
          final op = Op.values.firstWhere((o) => o.sign == sign);
          expect(g.join(i, j, op), isTrue);
          expect(g.tiles[j], int.parse(r));
        }
        expect(g.reached, isTrue);
        while (g.canUndo) {
          g.undo();
        }
        expect(g.tiles, g.round.numbers);
      }
    }
    expect(Op.divide.apply(7, 2), isNull);
    expect(Op.subtract.apply(3, 3), isNull);
  });

  test('Cross Sums has one answer, and hints reach it', () {
    for (final d in Difficulty.values) {
      for (var seed = 0; seed < 10; seed++) {
        final p = SumsPuzzle.generate(d, seed);
        expect(p.solutions(limit: 3), 1);
        final g = SumsGame(p);
        g.marks[p.keep.indexOf(true)] = SumMark.struck;
        while (!g.solved) {
          expect(g.hint(), isNotNull);
        }
        final copy = SumsGame.fromJson(roundTrip(g.toJson()));
        expect(copy.solved, isTrue);
      }
    }
  });

  test('Slide Puzzle is always solvable and pushes whole rows', () {
    for (final d in Difficulty.values) {
      for (var seed = 0; seed < 20; seed++) {
        final g = SlideGame(d, seed);
        final n = g.side;
        var swaps = 0;
        for (var i = 0; i < n * n; i++) {
          for (var j = i + 1; j < n * n; j++) {
            if (g.tiles[i] != 0 && g.tiles[j] != 0 && g.tiles[i] > g.tiles[j]) {
              swaps++;
            }
          }
        }
        // The textbook parity rule.
        expect(n.isOdd ? swaps.isEven : (swaps + g.gap ~/ n).isOdd, isTrue);
        expect(g.solved, isFalse);
      }
    }
    final g = SlideGame.fromJson({
      'side': 3,
      'tiles': [1, 2, 3, 4, 5, 6, 0, 7, 8],
      'moves': 0,
    });
    expect(g.push(4), isFalse);
    expect(g.push(8), isTrue);
    expect((g.solved, g.moves), (true, 2));
  });

  test('Pipeline can always be finished by turning', () {
    for (final d in Difficulty.values) {
      for (var seed = 0; seed < 25; seed++) {
        final g = PipesGame.deal(d, seed);
        expect(g.pipes.every((p) => p > 0 && p < 15), isTrue);
        expect(g.solved, isFalse);
        expect(g.fewest, greaterThan(0));
        final ends = g.pipes.fold(
          0,
          (s, p) => s + [1, 2, 4, 8].where((b) => p & b != 0).length,
        );
        // Exactly the openings of a tree: none to spare.
        expect(ends, 2 * (g.pipes.length - 1));
        expect(PipesGame.fromJson(roundTrip(g.toJson())).pipes, g.pipes);
      }
    }
  });

  group('Five Letters', () {
    test('the list is clean', () {
      final words = fiveLetterWords.split(' ');
      expect(words.toSet(), hasLength(words.length));
      expect(words.every((w) => RegExp(r'^[A-Z]{5}$').hasMatch(w)), isTrue);
    });

    test('repeated letters are marked only as often as they occur', () {
      FiveGame with_(String answer, [Difficulty d = Difficulty.medium]) =>
          Iterable.generate(
            5000,
            (s) => FiveGame(d, s),
          ).firstWhere((g) => g.answer == answer);
      final (a, p, r) = (Letter.absent, Letter.present, Letter.right);
      expect(with_('APPLE').judge('PAPER'), [p, p, r, p, a]);
      expect(with_('HOTEL').judge('LEVEL'), [a, a, a, r, r]);
      final strict = with_('HOTEL', Difficulty.master)..guesses.add('HELLO');
      expect(strict.objection('ABOUT'), contains('H belongs'));
      expect(strict.objection('HEROS'), contains('L'));
      expect(strict.objection('HOTEL'), isNull);
    });
  });

  test('Odd One Out: the odd word never fits the others', () {
    for (final d in Difficulty.values) {
      for (var seed = 0; seed < 40; seed++) {
        final g = OddGame(d, seed);
        while (!g.isOver) {
          expect(g.round.words.toSet(), hasLength(g.round.words.length));
          expect(g.round.words, contains(g.round.odd));
          expect(ambiguousWords.intersection(g.round.words.toSet()), isEmpty);
          expect(g.answer(g.round.odd, 1), isTrue);
          g.advance();
        }
        expect(g.won, isTrue);
      }
    }
  });

  test('Colour Clash clashes, and only Hard and up change the question', () {
    for (final d in Difficulty.values) {
      final g = ClashGame(d, 1);
      final asked = <bool>{};
      for (var i = 0; i < 60; i++) {
        asked.add(g.card.askInk);
        if (d != Difficulty.easy) expect(g.card.word, isNot(g.card.ink));
        expect(g.answer(g.card.answer), isTrue);
      }
      expect(asked.length, d.index >= 2 ? 2 : 1);
      expect((g.correct, g.won, g.multiplier), (60, true, 4));
    }
  });

  test('Number Hunt takes them in order and keeps found ones still', () {
    for (final d in Difficulty.values) {
      final g = HuntGame(d, 2);
      expect(g.touch(g.numbers.indexOf(2)), isFalse);
      while (!g.done) {
        final at = g.numbers.indexOf(g.next);
        expect(g.touch(at), isTrue);
        expect(g.isFound(at), isTrue);
        expect(g.touch(at), isNull);
      }
      expect(g.numbers.toSet(), hasLength(g.side * g.side));
      expect(g.performance(g.limit * 0.4), greaterThan(0.9));
    }
  });

  group('Four in a Row', () {
    test('the opponent wins when it can and blocks when it must', () {
      for (final d in Difficulty.values.skip(1)) {
        // It has three stacked in column 0, so do you in column 6.
        expect(fourReply(([6, 0, 6, 0, 5, 0, 6], d, 1)), 0);
        expect(fourReply(([6, 0, 6, 1, 6], d, 1)), 6);
      }
    });

    // Half as many games for the deep search, which costs far more.
    test('harder levels beat easier ones', () {
      int duel(Difficulty strong, Difficulty weak, int seed) {
        final moves = <int>[seed % 7];
        while (true) {
          final b = FourBoard.replay(moves);
          if (b.winningLine case final l?) return b.cells[l.first];
          if (b.isFull) return 0;
          // The weak side sees the board with colours swapped.
          if (moves.length.isOdd) {
            moves.add(fourReply((moves, strong, seed)));
          } else {
            moves.add(_weakFour(b, weak, seed + moves.length));
          }
        }
      }

      var lost = 0;
      for (var s = 0; s < 8; s++) {
        if (duel(Difficulty.hard, Difficulty.easy, s) == 1) lost++;
      }
      expect(lost, lessThanOrEqualTo(1));
    });

    test('Master answers in reasonable time', () {
      final w = Stopwatch()..start();
      fourReply(([3, 3, 2, 4], Difficulty.master, 1));
      expect(w.elapsedMilliseconds, lessThan(4000));
    });
  });

  group('Reversi', () {
    test('opening moves and flips', () {
      final b = ReversiBoard();
      expect(b.moves(1), [19, 26, 37, 44]);
      expect(b.play(19, 1), [27]);
      expect((b.count(1), b.count(-1)), (4, 1));
    });

    test('games finish, and Hard beats a random player', () {
      var wins = 0;
      for (var s = 0; s < 6; s++) {
        final b = ReversiBoard();
        final random = Random(s);
        while (!b.isOver) {
          final mine = b.moves(1);
          if (mine.isNotEmpty) b.play(mine[random.nextInt(mine.length)], 1);
          final reply = reversiReply((b.cells, Difficulty.hard, s));
          if (reply >= 0) b.play(reply, -1);
        }
        if (b.count(-1) > b.count(1)) wins++;
      }
      expect(wins, greaterThanOrEqualTo(5));
    });
  });
}

int _weakFour(FourBoard b, Difficulty d, int seed) {
  final open = [
    for (var c = 0; c < 7; c++)
      if (b.canDrop(c)) c,
  ];
  return open[Random(seed).nextInt(open.length)];
}
