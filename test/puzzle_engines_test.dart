import 'dart:convert';
import 'dart:math';

import 'package:brain_arena/games/block_puzzle/blocks_engine.dart';
import 'package:brain_arena/games/game_definition.dart';
import 'package:brain_arena/games/logic_grid/grid_engine.dart';
import 'package:brain_arena/games/minesweeper/mines_engine.dart';
import 'package:brain_arena/games/number_merge/merge_engine.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> roundTrip(Map<String, dynamic> json) =>
    jsonDecode(jsonEncode(json)) as Map<String, dynamic>;

void main() {
  group('Number Merge', () {
    MergeGame board(List<int> cells, [Difficulty d = Difficulty.easy]) =>
        MergeGame.fromJson(d, 1, {
          'cells': cells,
          'score': 0,
          'moves': 0,
          'undos': 3,
          'spawned': 9,
        });

    test('each tile merges once per move, nearest the wall first', () {
      final g = board([2, 2, 2, 2, 4, 4, 8, 0, 2, 0, 0, 2, 0, 0, 0, 0]);
      expect(g.slide(Slide.left), 4 + 4 + 8 + 4);
      final c = g.cells;
      expect(c.sublist(0, 2), [4, 4]);
      expect(c.sublist(4, 6), [8, 8]);
      expect(c[8], 4);
      expect(g.absorbed, hasLength(4));
    });

    test('slides every way', () {
      for (final (d, at) in [
        (Slide.left, 4),
        (Slide.right, 7),
        (Slide.up, 1),
        (Slide.down, 13),
      ]) {
        final g = board([for (var i = 0; i < 16; i++) i == 5 ? 2 : 0]);
        g.slide(d);
        expect(g.tiles.first.cell, at, reason: '$d');
      }
    });

    test('a move that changes nothing is not a move', () {
      final g = board([2, 0, 0, 0, 4, 0, 0, 0, 2, 0, 0, 0, 8, 0, 0, 0]);
      expect(g.slide(Slide.left), isNull);
      expect((g.moves, g.tiles.length), (0, 4));
    });

    test('undo restores the board and runs out', () {
      final g = board([2, 2, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0]);
      final before = g.cells;
      g
        ..slide(Slide.left)
        ..undo();
      expect(g.cells, before);
      expect((g.score, g.undosLeft), (0, 2));
      expect(g.canUndo, isFalse);
    });

    test('knows when it is stuck and when it is won', () {
      final stuck = [2, 4, 2, 4, 4, 2, 4, 2, 2, 4, 2, 4, 4, 2, 4, 2];
      expect(board(stuck).isStuck, isTrue);
      expect(board([...stuck]..[0] = 4).isStuck, isFalse);
      final g = board([128, 128, ...List.filled(14, 0)])..slide(Slide.left);
      expect(g.won, isTrue);
      expect(g.performance, 1);
    });

    test('a continued game deals what it would have dealt', () {
      final a = MergeGame(Difficulty.hard, 42);
      for (var i = 0; i < 30; i++) {
        a.slide(Slide.values[i % 4]);
      }
      final b = MergeGame.fromJson(Difficulty.hard, 42, roundTrip(a.toJson()));
      for (var i = 0; i < 30; i++) {
        expect(a.slide(Slide.values[i % 4]), b.slide(Slide.values[i % 4]));
        expect(a.cells, b.cells);
      }
    });
  });

  group('Minesweeper', () {
    for (final d in Difficulty.values) {
      test('${d.label} fields fall to reasoning alone', () {
        for (var seed = 0; seed < 6; seed++) {
          final watch = Stopwatch()..start();
          final field = MineField.generate(d, seed);
          final (_, _, wanted) = MineField.shape(d);
          expect(field.mines.length, greaterThan(wanted * 0.85));
          expect(field.counts[field.start], 0);
          expect(watch.elapsedMilliseconds, lessThan(8000));

          // Play it through with nothing but hints.
          final g = MinesGame(field);
          while (!g.cleared) {
            final proof = g.hint();
            expect(proof, isNotNull, reason: '$d $seed');
            expect(proof!.safe.intersection(field.mines), isEmpty);
            expect(field.mines.containsAll(proof.mines), isTrue);
            g.take(proof);
          }
          expect(g.hit, isEmpty);
        }
      });
    }

    MineField small() => MineField(4, 4, {0, 3}, 12);

    test('mines cost lives, flags protect, numbers open their neighbours', () {
      final g = MinesGame(small());
      expect(g.cleared, isFalse);
      expect(g.dig(0), Dig.mine);
      expect(g.hit, {0});
      expect(g.toggleFlag(3), isTrue);
      expect(g.dig(3), Dig.ignored);
      expect(g.minesLeft, 0);
      // Both squares left touch 5, whose one mine is already found.
      expect(g.dig(5), Dig.cleared);
    });

    test('a flag on a safe square is pointed out', () {
      final g = MinesGame(small())..toggleFlag(1);
      MineProof? proof;
      for (var i = 0; i < 9; i++) {
        proof = g.hint();
        if (proof == null || proof.safe.contains(1)) break;
        g.take(proof);
      }
      expect(proof!.safe, contains(1));
      expect(proof.text, contains('flag on a safe square'));
    });

    test('survives saving', () {
      final g = MinesGame(MineField.generate(Difficulty.easy, 3));
      g.toggleFlag(g.field.mines.first);
      final b = MinesGame.fromJson(roundTrip(g.toJson()));
      expect(b.open, g.open);
      expect(b.flags, g.flags);
      expect(b.field.mines, g.field.mines);
    });
  });

  group('Block Puzzle', () {
    test('full rows and columns clear together and pay more', () {
      final g = BlocksGame(Difficulty.easy, 1);
      for (var i = 0; i < 8; i++) {
        if (i != 3) g.cells[2 * 8 + i] = true;
        if (i != 2) g.cells[i * 8 + 3] = true;
      }
      g.hand = [
        Piece.drawn(['#']),
        null,
        null,
      ];
      // Row 2 and column 3 cross at the gap.
      final p = g.place(0, 3, 2)!;
      expect(g.lines, 2);
      expect(p.cleared, hasLength(15));
      expect(p.points, 1 + 30);
      expect(g.cells.any((c) => c), isFalse);
      expect(g.hand.nonNulls, hasLength(3));
    });

    test('pieces cannot overlap or leave the court', () {
      final g = BlocksGame(Difficulty.easy, 1)
        ..hand = [
          Piece.drawn(['##']),
          null,
          null,
        ];
      expect(g.fits(0, 7, 0), isFalse);
      expect(g.fits(0, -1, 0), isFalse);
      g.cells[1] = true;
      expect(g.place(0, 0, 0), isNull);
      expect(g.place(0, 2, 0), isNotNull);
    });

    test('a simple careful player can win every level', () {
      for (final d in Difficulty.values) {
        var wins = 0;
        for (var seed = 0; seed < 12; seed++) {
          final g = BlocksGame(d, seed);
          while (!g.won && !g.isStuck) {
            (int, int, int)? best;
            var top = double.negativeInfinity;
            for (var s = 0; s < 3; s++) {
              for (var y = 0; y < 8; y++) {
                for (var x = 0; x < 8; x++) {
                  if (!g.fits(s, x, y)) continue;
                  final value = _judge(g, s, x, y);
                  if (value > top) {
                    top = value;
                    best = (s, x, y);
                  }
                }
              }
            }
            final (s, x, y) = best!;
            g.place(s, x, y);
          }
          if (g.won) wins++;
        }
        // ignore: avoid_print
        print('blocks ${d.label}: $wins/12');
        expect(wins, greaterThanOrEqualTo(4), reason: d.label);
      }
    });

    test('survives saving, down to the next hand', () {
      final a = BlocksGame(Difficulty.medium, 9);
      final b = BlocksGame.fromJson(
        Difficulty.medium,
        9,
        roundTrip(a.toJson()),
      );
      void playOne(BlocksGame g) {
        for (var s = 0; s < 3; s++) {
          for (var i = 0; i < 64; i++) {
            if (g.place(s, i % 8, i ~/ 8) != null) return;
          }
        }
      }

      for (var i = 0; i < 6; i++) {
        playOne(a);
        playOne(b);
      }
      expect(a.toJson(), b.toJson());
    });
  });

  group('Logic Grid', () {
    for (final d in Difficulty.values) {
      test('${d.label} puzzles have one answer and no spare clue', () {
        var most = 0;
        for (var seed = 0; seed < (d == Difficulty.master ? 8 : 25); seed++) {
          final p = LogicPuzzle.generate(d, seed);
          final all = LogicPuzzle.everyMatching(p.size);
          int fitting(Iterable<Clue> clues) =>
              all.where((m) => clues.every((c) => c.holds(m))).length;
          expect(fitting(p.clues), 1, reason: '$d $seed');
          expect(p.clues.every((c) => c.holds(p.solution)), isTrue);
          for (final c in p.clues) {
            expect(fitting(p.clues.where((o) => o != c)), greaterThan(1));
          }
          most = max(most, p.clues.length);
        }
        // ignore: avoid_print
        print('grid ${d.label}: up to $most clues');
        expect(most, lessThanOrEqualTo(11));
      });
    }

    Pair pair(int person, int facet, int item) =>
        (row: (facet: 0, item: person), column: (facet: facet, item: item));

    test('a ball crosses out its rivals, and lifting it brings them back', () {
      final g = LogicGame(LogicPuzzle.generate(Difficulty.easy, 1));
      final p = pair(0, 1, 0);
      g
        ..cycle(p)
        ..cycle(p);
      expect(g.at(p), GridMark.yes);
      expect(g.at(pair(1, 1, 0)), GridMark.no);
      expect(g.at(pair(0, 1, 2)), GridMark.no);
      expect(g.at(pair(0, 2, 0)), GridMark.none);
      g.cycle(p);
      expect(g.marks, isEmpty);
    });

    test('hints correct mistakes first, then lead to the answer', () {
      final puzzle = LogicPuzzle.generate(Difficulty.medium, 4);
      final g = LogicGame(puzzle);
      final wrong = [
        for (var i = 0; i < 4; i++) pair(0, 1, i),
      ].firstWhere((p) => !puzzle.belongs(p.row, p.column));
      g.place(wrong);
      expect(g.hint()!.$2, isTrue);
      var guard = 0;
      while (!g.isRight && guard++ < 60) {
        g.hint();
      }
      expect(g.isRight, isTrue);
      final copy = LogicGame.restore(puzzle, roundTrip(g.toJson()));
      expect(copy.marks, g.marks);
      expect(copy.hints, g.hints);
    });
  });
}

double _judge(BlocksGame g, int slot, int x, int y) {
  final p = g.hand[slot]!;
  final board = List.of(g.cells);
  for (final (dx, dy) in p.spots) {
    board[(y + dy) * 8 + x + dx] = true;
  }
  var lines = 0;
  final full = <int>{};
  for (var i = 0; i < 8; i++) {
    final row = [for (var k = 0; k < 8; k++) i * 8 + k];
    final column = [for (var k = 0; k < 8; k++) k * 8 + i];
    for (final line in [row, column]) {
      if (line.every((c) => board[c])) {
        lines++;
        full.addAll(line);
      }
    }
  }
  for (final c in full) {
    board[c] = false;
  }
  // Fewer edges between filled and empty means tidier open space.
  var edges = 0;
  bool at(int x, int y) => x < 0 || y < 0 || x > 7 || y > 7 || board[y * 8 + x];
  for (var i = 0; i < 64; i++) {
    if (board[i]) continue;
    final (cx, cy) = (i % 8, i ~/ 8);
    for (final (dx, dy) in [(1, 0), (-1, 0), (0, 1), (0, -1)]) {
      if (at(cx + dx, cy + dy)) edges++;
    }
  }
  return lines * 8.0 + p.spots.length * 0.6 - edges;
}
