import 'package:brain_arena/games/game_definition.dart';
import 'package:brain_arena/games/sudoku/sudoku_engine.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final difficulty in Difficulty.values) {
    test(
      '${difficulty.label} puzzles have one solution and the right grade',
      () {
        for (var seed = 1; seed <= 6; seed++) {
          final p = SudokuPuzzle.generate(difficulty, seed);
          expect(countSolutions(p.givens), 1, reason: 'seed $seed');
          expect(gradeSudoku(p.givens), difficulty, reason: 'seed $seed');
          for (final unit in units) {
            expect(unit.map((i) => p.solution[i]).toSet(), hasLength(9));
          }
          for (var i = 0; i < 81; i++) {
            if (p.givens[i] != 0) expect(p.givens[i], p.solution[i]);
          }
        }
      },
    );
  }

  test('the same seed gives the same puzzle', () {
    expect(
      SudokuPuzzle.generate(Difficulty.medium, 7).givens,
      SudokuPuzzle.generate(Difficulty.medium, 7).givens,
    );
  });

  test('a grid that breaks the rules has no solutions', () {
    expect(countSolutions([5, 5, ...List.filled(79, 0)]), 0);
  });

  test('following hints alone solves every level, and never lies', () {
    for (final difficulty in Difficulty.values) {
      final game = SudokuGame(SudokuPuzzle.generate(difficulty, 3));
      var steps = 0;
      while (!game.isSolved) {
        final hint = game.hint()!;
        expect(hint.digit, game.puzzle.solution[hint.cell]);
        game.enter(hint.cell, hint.digit);
        expect(++steps, lessThan(82));
      }
      expect(game.hint(), isNull);
    }
  });

  group('playing', () {
    late SudokuGame game;
    late int empty;
    setUp(() {
      game = SudokuGame(SudokuPuzzle.generate(Difficulty.easy, 1));
      empty = game.values.indexOf(0);
    });

    test('a hint points out a mistake before anything else', () {
      final wrong = game.puzzle.solution[empty] % 9 + 1;
      game.enter(empty, wrong);
      final hint = game.hint()!;
      expect((hint.cell, hint.digit), (empty, 0));
    });

    test('givens cannot be changed', () {
      final given = game.values.indexWhere((v) => v != 0);
      final before = game.values[given];
      game
        ..enter(given, before % 9 + 1)
        ..erase(given);
      expect(game.values[given], before);
      expect(game.canUndo, isFalse);
    });

    test('placing a digit clears it from notes nearby, and undo restores', () {
      final digit = game.puzzle.solution[empty];
      final peer = peers[empty].firstWhere((i) => game.values[i] == 0);
      game
        ..toggleNote(peer, digit)
        ..enter(empty, digit);
      expect(game.notes[peer], 0);
      game.undo();
      expect(game.notes[peer], 1 << digit);
      expect(game.values[empty], 0);
    });

    test('repeats are reported on both cells', () {
      final peer = peers[empty].firstWhere((i) => game.values[i] != 0);
      game.enter(empty, game.values[peer]);
      expect(game.conflicts, containsAll([empty, peer]));
    });

    test('survives saving and loading', () {
      game
        ..enter(empty, game.puzzle.solution[empty])
        ..hints = 2;
      final loaded = SudokuGame.fromJson(game.toJson());
      expect(loaded.values, game.values);
      expect(loaded.puzzle.givens, game.puzzle.givens);
      expect(loaded.hints, 2);
    });
  });
}
