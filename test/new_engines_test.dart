import 'dart:convert';
import 'dart:math';

import 'package:brain_arena/games/dots_boxes/boxes_engine.dart';
import 'package:brain_arena/games/eye_ball/eye_engine.dart';
import 'package:brain_arena/games/game_definition.dart';
import 'package:brain_arena/games/light_dark/light_engine.dart';
import 'package:brain_arena/games/look_back/back_engine.dart';
import 'package:brain_arena/games/turned/turned_engine.dart';
import 'package:brain_arena/games/vowel_play/vowel_engine.dart';
import 'package:brain_arena/games/weigh_up/weigh_engine.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> roundTrip(Map<String, dynamic> j) =>
    jsonDecode(jsonEncode(j)) as Map<String, dynamic>;

/// Counts full boards that keep the rules, stopping at two. Plain trial and
/// error, so it shares nothing with the solver it checks.
int countLight(int side, List<int> givens) {
  final cells = List.of(givens);
  final lines = LightPuzzle.linesOf(side);
  bool legal() => lines.every((line) {
    for (final v in const [1, -1]) {
      var run = 0, all = 0;
      for (final c in line) {
        run = cells[c] == v ? run + 1 : 0;
        if (cells[c] == v) all++;
        if (run == 3 || all > side ~/ 2) return false;
      }
    }
    return true;
  });
  var found = 0;
  void fill(int from) {
    if (found > 1) return;
    final i = cells.indexOf(0, from);
    if (i < 0) {
      found++;
      return;
    }
    for (final v in const [1, -1]) {
      cells[i] = v;
      if (legal()) fill(i + 1);
    }
    cells[i] = 0;
  }

  fill(0);
  return found;
}

void main() {
  group('Light and Dark', () {
    test('boards have one answer, and hints always lead to it', () {
      for (final d in Difficulty.values) {
        for (var seed = 0; seed < 6; seed++) {
          final p = LightPuzzle.generate(d, seed);
          expect(p.givens, contains(0));
          if (d != Difficulty.master) {
            expect(countLight(p.side, p.givens), 1, reason: '$d $seed');
          }
          final g = LightGame(p);
          while (!g.solved) {
            expect(g.hint(), isNotNull);
            expect(g.faults, isEmpty);
          }
          expect(g.cells, p.solution);
          expect(g.hint(), isNull);
        }
      }
    });

    test('mistakes show, hints mend them, and games survive saving', () {
      final g = LightGame(LightPuzzle.generate(Difficulty.easy, 2));
      final fixed = g.puzzle.givens.indexWhere((c) => c != 0);
      expect(g.cycle(fixed), isFalse);
      final at = g.puzzle.givens.indexOf(0);
      while (g.cells[at] != -g.puzzle.solution[at]) {
        g.cycle(at);
      }
      final copy = LightGame.fromJson(roundTrip(g.toJson()));
      expect(copy.cells, g.cells);
      expect(copy.hint(), at);
      expect(copy.cells[at], g.puzzle.solution[at]);
    });
  });

  test('Look Back mixes answers and can be won or lost', () {
    for (final d in Difficulty.values) {
      for (var seed = 0; seed < 20; seed++) {
        final g = BackGame(d, seed);
        expect(g.places.length, g.questions + g.back);
        var same = 0;
        while (!g.isOver) {
          if (g.asking) {
            if (g.isSame) same++;
            expect(g.answer(g.isSame, 1), isTrue);
          }
          g.advance();
        }
        expect((g.won, g.correct, g.performance), (true, g.questions, 1.0));
        expect(same, inExclusiveRange(0, g.questions));
      }
    }
    final g = BackGame(Difficulty.easy, 1);
    while (!g.isOver) {
      if (g.asking) g.answer(null, 0);
      g.advance();
    }
    expect((g.won, g.misses), (false, 3));
  });

  test('Weigh It Up never ties and shows true values', () {
    for (final d in Difficulty.values) {
      for (var seed = 0; seed < 20; seed++) {
        final g = WeighGame(d, seed);
        while (!g.isOver) {
          expect(g.left.value, isNot(g.right.value));
          for (final w in [g.left, g.right]) {
            expect(w.value, _work(w.text), reason: w.text);
          }
          g
            ..answer(left: g.leftIsHeavier, timeLeft: 1)
            ..advance();
        }
        expect((g.won, g.performance), (true, 1.0));
      }
    }
  });

  test('Turned or Flipped only uses shapes with a real mirror image', () {
    expect(isOwnMirror([(0, 0), (1, 0), (2, 0), (1, 1)]), isTrue);
    expect(isOwnMirror([(0, 0), (0, 1), (0, 2), (1, 2)]), isFalse);
    for (final d in Difficulty.values) {
      final g = TurnedGame(d, 7);
      var flips = 0;
      while (!g.isOver) {
        expect(isOwnMirror(g.round.shape), isFalse);
        expect(g.round.degrees, isNot(0));
        if (g.round.flipped) flips++;
        g
          ..answer(flipped: g.round.flipped, timeLeft: 1)
          ..advance();
      }
      expect(g.won, isTrue);
      expect(flips, inExclusiveRange(0, TurnedGame.rounds));
    }
  });

  test('Vowel Play', () {
    for (final d in Difficulty.values) {
      final seen = <String>{};
      final g = VowelGame(d, 11);
      while (!g.isOver) {
        expect(seen.add(g.word), isTrue);
        for (final i in g.gaps) {
          expect(g.isFull, isFalse);
          g.typed.add(g.word[i]);
        }
        expect(g.judge(1), isTrue);
        g.advance();
      }
      expect((g.won, seen.length), (true, VowelGame.rounds));
    }
    final g = VowelGame(Difficulty.easy, 1);
    expect(g.judge(0), isFalse);
  });

  test('Eye on the Ball: balls stay on court, apart, and at one pace', () {
    for (final d in Difficulty.values) {
      for (var seed = 0; seed < 5; seed++) {
        final g = EyeGame(d, seed);
        while (!g.isOver) {
          final ticks = g.travel.inMicroseconds ~/ EyeGame.step.inMicroseconds;
          for (var t = 0; t < ticks; t++) {
            g.tick();
          }
          for (final (i, a) in g.balls.indexed) {
            expect(a.x, inInclusiveRange(EyeGame.radius, 1 - EyeGame.radius));
            expect(
              a.y,
              inInclusiveRange(EyeGame.radius, EyeGame.height - EyeGame.radius),
            );
            expect(sqrt(a.dx * a.dx + a.dy * a.dy), closeTo(g.speed, 1e-6));
            for (final b in g.balls.skip(i + 1)) {
              // Never so close that one hides another.
              expect(
                sqrt(pow(a.x - b.x, 2) + pow(a.y - b.y, 2)),
                greaterThan(EyeGame.radius * 1.6),
              );
            }
          }
          for (var i = 0; i < g.targets; i++) {
            expect(g.at(g.balls[i].x, g.balls[i].y), i);
            g.pick(i);
          }
          expect(g.roundDone, isTrue);
          g.advance();
        }
        expect((g.won, g.performance), (true, 1.0));
      }
    }
  });

  group('Dots and Boxes', () {
    test('closing a box earns it and another go', () {
      final b = BoxBoard(3, 3);
      final [top, bottom, left, right] = b.sidesOf(4);
      expect((b.draw(top), b.turn), (0, -1));
      expect((b.draw(bottom), b.turn), (0, 1));
      expect((b.draw(left), b.turn), (0, -1));
      expect((b.draw(right), b.turn), (1, -1));
      expect(b.owner[4], -1);
      // Every line touches exactly the boxes that count it as a side.
      for (var l = 0; l < b.drawn.length; l++) {
        expect(b.boxesBy(l), [
          for (var i = 0; i < 9; i++)
            if (b.sidesOf(i).contains(l)) i,
        ]);
      }
    });

    test('takes what it is given', () {
      final b = BoxBoard(3, 5);
      final sides = b.sidesOf(7);
      final moves = sides.take(3).toList();
      final reply = boxesReply((3, 5, moves, Difficulty.medium, 1));
      expect(reply, sides.last);
    });

    test('harder opponents beat easier ones, and no game is drawn', () {
      int match(Difficulty a, Difficulty b, int seed) {
        final moves = <int>[];
        final board = BoxBoard(3, 5);
        while (!board.isFull) {
          final d = board.turn == 1 ? a : b;
          final line = boxesReply((3, 5, moves, d, seed));
          expect(board.drawn[line], 0);
          board.draw(line);
          moves.add(line);
        }
        expect(board.count(1) + board.count(-1), 15);
        return board.count(1) > board.count(-1) ? 1 : 0;
      }

      var wins = 0;
      for (var seed = 0; seed < 12; seed++) {
        wins += match(Difficulty.master, Difficulty.medium, seed);
        wins += 1 - match(Difficulty.easy, Difficulty.hard, seed);
      }
      expect(wins, greaterThan(18));
    });

    test('the deepest reply is quick enough', () {
      final moves = List.generate(60, (i) => i)..shuffle(Random(3));
      final watch = Stopwatch()..start();
      boxesReply((5, 5, moves.take(43).toList(), Difficulty.master, 1));
      expect(watch.elapsedMilliseconds, lessThan(2500));
    });
  });
}

int _work(String text) {
  if (text.contains('%')) {
    final [per, n] = text.split('% of ').map(int.parse).toList();
    expect(per * n % 100, 0);
    return per * n ~/ 100;
  }
  final [a, sign, b] = text.split(' ');
  return switch (sign) {
    '+' => int.parse(a) + int.parse(b),
    '−' => int.parse(a) - int.parse(b),
    _ => int.parse(a) * int.parse(b),
  };
}
