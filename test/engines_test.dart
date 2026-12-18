import 'dart:math';

import 'package:brain_arena/games/game_definition.dart';
import 'package:brain_arena/games/math_sprint/sprint_engine.dart';
import 'package:brain_arena/games/pattern_recall/recall_engine.dart';
import 'package:brain_arena/games/ricochet/ricochet_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Ricochet', () {
    test('mirrors turn the ball the way they look', () {
      final board = RicochetBoard(
        size: 3,
        entry: (side: Heading.left, index: 1),
        mirrors: {(x: 1, y: 1): Mirror.rising},
      );
      expect(board.shot.exit, (side: Heading.up, index: 1));
      expect(board.shot.bounces, [1]);
    });

    test('every generated shot is fair, in range and reversible', () {
      final random = Random(1);
      for (final d in Difficulty.values) {
        for (var round = 0; round < RicochetRound.count; round++) {
          for (var i = 0; i < 20; i++) {
            final r = RicochetRound.at(d, round);
            final b = RicochetBoard.random(
              random,
              size: r.size,
              mirrors: r.mirrors,
              minBounces: r.minBounces,
              maxBounces: r.maxBounces,
            );
            expect(
              b.shot.bounces.length,
              inInclusiveRange(r.minBounces, r.maxBounces),
              reason: '$d round $round',
            );
            // The entry gate is not tappable, so it must never be the answer.
            expect(b.shot.exit, isNot(b.entry));
            expect(b.trace(b.shot.exit).exit, b.entry);
          }
        }
      }
    });
  });

  group('Pattern Recall', () {
    void solve(RecallGame g) {
      for (final t in g.round.tiles) {
        g.tap(t);
      }
      g.advance(success: true);
    }

    test('ten clean rounds win and grow by a tile each', () {
      final g = RecallGame(Difficulty.easy, 1);
      expect(g.round.tiles, hasLength(3));
      while (!g.isOver) {
        solve(g);
      }
      expect(g.won, isTrue);
      expect(g.recalled, 10);
      expect(g.performance, 1);
      expect(g.longest, 8); // Half of a 4x4 court is the ceiling.
    });

    test('a miss shortens the next pattern, three end the game', () {
      final g = RecallGame(Difficulty.medium, 1);
      solve(g);
      expect(g.round.tiles, hasLength(5));
      for (var i = 0; i < 3; i++) {
        final wrong = List.generate(
          25,
          (i) => i,
        ).firstWhere((c) => !g.round.tiles.contains(c));
        expect(g.tap(wrong), RecallTap.miss);
        if (i < 2) g.advance(success: false);
      }
      expect(g.isOver, isTrue);
      expect(g.won, isFalse);
    });

    test('tapping a found tile again changes nothing', () {
      final g = RecallGame(Difficulty.easy, 1);
      final t = g.round.tiles.first;
      expect(g.tap(t), RecallTap.hit);
      expect(g.tap(t), RecallTap.ignored);
      expect(g.misses, 0);
    });

    test('the court turns on Hard and Master only', () {
      for (final d in Difficulty.values) {
        final turns = RecallGame(d, 4).round.quarterTurns;
        expect(turns != 0, d.index >= Difficulty.hard.index);
      }
    });
  });

  group('Math Sprint', () {
    int evaluate(Sum s) {
      final text = '${s.before} ${s.answer} ${s.after}';
      final [left, right] = text.contains('=') && s.after.contains('=')
          ? text.split('=')
          : [s.before.replaceAll('=', ''), '${s.answer}'];
      final t = left.trim().split(RegExp(r'\s+'));
      int apply(int a, String op, int b) => switch (op) {
        '+' => a + b,
        '−' => a - b,
        '×' => a * b,
        '÷' when a % b == 0 => a ~/ b,
        _ => throw StateError(text),
      };
      var value = int.parse(t[0]);
      for (var i = 1; i < t.length; i += 2) {
        value = apply(value, t[i], int.parse(t[i + 1]));
      }
      return value - int.parse(right.trim());
    }

    void answer(SprintGame g) {
      for (final digit in '${g.sum.answer}'.split('')) {
        g.press(int.parse(digit));
      }
    }

    test('every sum is true, whole and not negative', () {
      for (final d in Difficulty.values) {
        for (var seed = 0; seed < 20; seed++) {
          final g = SprintGame(d, seed);
          for (var i = 0; i < 40; i++) {
            expect(
              evaluate(g.sum),
              0,
              reason: '${g.sum.before}_${g.sum.after}',
            );
            expect(g.sum.answer, greaterThanOrEqualTo(0));
            answer(g);
          }
          expect(g.correct, 40);
        }
      }
    });

    test('a run multiplies points and a wrong answer ends it', () {
      final g = SprintGame(Difficulty.easy, 1);
      for (var i = 0; i < 5; i++) {
        answer(g);
      }
      expect(g.score, 50);
      expect(g.multiplier, 2);
      final right = '${g.sum.answer}';
      final wrong = right.startsWith('9') ? '1' : '9';
      SprintResult? last;
      for (var i = 0; i < right.length; i++) {
        last = g.press(int.parse(wrong));
      }
      expect(last, SprintResult.wrong);
      expect((g.combo, g.multiplier, g.typed, g.bestCombo), (0, 1, '', 5));
    });
  });
}
