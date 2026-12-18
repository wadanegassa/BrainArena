import 'dart:math';

import '../game_definition.dart';

/// 1 is light, -1 dark, 0 empty.
///
/// No three alike side by side, and as many light as dark in every line.
class LightPuzzle {
  const LightPuzzle(this.side, this.givens, this.solution);

  factory LightPuzzle.generate(Difficulty difficulty, int seed) {
    final side = const [6, 8, 8, 10][difficulty.index];
    final random = Random(seed);
    final solution = _fill(side, random);
    final cells = List.of(solution);
    // Easy and Medium fall to the two rules as written. Harder boards also
    // need a whole line to be thought through.
    final deep = difficulty.index >= Difficulty.hard.index;
    final spare = difficulty == Difficulty.easy ? 14 : 0;
    var left = cells.length;
    for (final i in List.generate(cells.length, (i) => i)..shuffle(random)) {
      if (left <= spare) break;
      cells[i] = 0;
      if (solve(side, cells, deep: deep).contains(0)) {
        cells[i] = solution[i];
      } else {
        left--;
      }
    }
    return LightPuzzle(side, cells, solution);
  }

  final int side;
  final List<int> givens;
  final List<int> solution;

  static List<List<int>> linesOf(int side) => [
    for (var y = 0; y < side; y++)
      [for (var x = 0; x < side; x++) y * side + x],
    for (var x = 0; x < side; x++)
      [for (var y = 0; y < side; y++) y * side + x],
  ];

  /// Every legal line of [side], as values.
  static List<List<int>> _patterns(int side) {
    final out = <List<int>>[];
    void grow(List<int> line) {
      if (line.length == side) {
        out.add(List.of(line));
        return;
      }
      for (final v in const [1, -1]) {
        final n = line.length;
        if (n >= 2 && line[n - 1] == v && line[n - 2] == v) continue;
        if (line.where((c) => c == v).length == side ~/ 2) continue;
        line.add(v);
        grow(line);
        line.removeLast();
      }
    }

    grow([]);
    return out;
  }

  static List<int> _fill(int side, Random random) {
    final patterns = _patterns(side);
    final cells = <int>[];
    bool fits(List<int> row) {
      final y = cells.length ~/ side;
      for (var x = 0; x < side; x++) {
        var same = 0;
        for (var k = 0; k < y; k++) {
          if (cells[k * side + x] == row[x]) same++;
        }
        if (same == side ~/ 2) return false;
        if (y >= 2 &&
            cells[(y - 1) * side + x] == row[x] &&
            cells[(y - 2) * side + x] == row[x]) {
          return false;
        }
      }
      return true;
    }

    bool place() {
      if (cells.length == side * side) return true;
      // A handful of tries per row, then back up, keeps the worst case short.
      for (final row in (List.of(patterns)..shuffle(random)).where(fits)) {
        cells.addAll(row);
        if (place()) return true;
        cells.length -= side;
      }
      return false;
    }

    place();
    return cells;
  }

  /// Fills in all that follows from [start] by logic alone. [onStep] hears of
  /// each cell in turn; returning true stops there.
  static List<int> solve(
    int side,
    List<int> start, {
    required bool deep,
    bool Function(int cell, int value)? onStep,
  }) {
    final cells = List.of(start);
    final lines = linesOf(side);
    final patterns = deep ? _patterns(side) : const <List<int>>[];
    var moved = true;
    while (moved) {
      moved = false;
      for (final line in lines) {
        final found = _obvious(line, cells);
        if (found.isEmpty && deep) {
          found.addAll(_thorough(line, cells, patterns));
        }
        for (final MapEntry(key: cell, value: value) in found.entries) {
          cells[cell] = value;
          moved = true;
          if (onStep?.call(cell, value) ?? false) return cells;
        }
      }
    }
    return cells;
  }

  static Map<int, int> _obvious(List<int> line, List<int> cells) {
    final out = <int, int>{};
    for (var i = 0; i + 2 < line.length; i++) {
      final three = [line[i], line[i + 1], line[i + 2]];
      final sum = three.fold(0, (s, c) => s + cells[c]);
      final gap = three.where((c) => cells[c] == 0);
      if (sum.abs() == 2 && gap.length == 1) out[gap.first] = -sum.sign;
    }
    if (out.isNotEmpty) return out;
    for (final v in const [1, -1]) {
      if (line.where((c) => cells[c] == v).length != line.length ~/ 2) continue;
      for (final c in line) {
        if (cells[c] == 0) out[c] = -v;
      }
    }
    return out;
  }

  static Map<int, int> _thorough(
    List<int> line,
    List<int> cells,
    List<List<int>> patterns,
  ) {
    final sums = List.filled(line.length, 0);
    var count = 0;
    next:
    for (final p in patterns) {
      for (var i = 0; i < line.length; i++) {
        final have = cells[line[i]];
        if (have != 0 && have != p[i]) continue next;
      }
      count++;
      for (var i = 0; i < line.length; i++) {
        sums[i] += p[i];
      }
    }
    return {
      if (count > 0)
        for (var i = 0; i < line.length; i++)
          if (cells[line[i]] == 0 && sums[i].abs() == count)
            line[i]: sums[i].sign,
    };
  }
}

class LightGame {
  LightGame(this.puzzle) : cells = List.of(puzzle.givens);

  LightGame.fromJson(Map<String, dynamic> j)
    : puzzle = LightPuzzle(
        j['side'] as int,
        (j['givens'] as List).cast<int>(),
        (j['solution'] as List).cast<int>(),
      ),
      cells = (j['cells'] as List).cast<int>().toList(),
      hints = j['hints'] as int;

  final LightPuzzle puzzle;
  final List<int> cells;
  int hints = 0;

  int get side => puzzle.side;
  int get left => cells.where((c) => c == 0).length;
  bool get solved => left == 0 && faults.isEmpty;
  bool isGiven(int i) => puzzle.givens[i] != 0;
  bool get untouched {
    for (var i = 0; i < cells.length; i++) {
      if (cells[i] != puzzle.givens[i]) return false;
    }
    return true;
  }

  /// Empty, light, dark, and round again.
  bool cycle(int i) {
    if (isGiven(i)) return false;
    cells[i] = const {0: 1, 1: -1, -1: 0}[cells[i]]!;
    return true;
  }

  void clear() => cells.setAll(0, puzzle.givens);

  /// Cells that break a rule as the board stands.
  Set<int> get faults {
    final out = <int>{};
    for (final line in LightPuzzle.linesOf(side)) {
      for (var i = 0; i + 2 < side; i++) {
        final three = line.sublist(i, i + 3);
        if (three.fold(0, (s, c) => s + cells[c]).abs() == 3) out.addAll(three);
      }
      for (final v in const [1, -1]) {
        final same = line.where((c) => cells[c] == v);
        if (same.length > side ~/ 2) out.addAll(same);
      }
    }
    return out;
  }

  /// Corrects a mistake if there is one, or else fills the next cell that
  /// can be worked out. Returns the cell.
  int? hint() {
    if (solved) return null;
    int? at;
    for (var i = 0; i < cells.length && at == null; i++) {
      if (cells[i] != 0 && cells[i] != puzzle.solution[i]) at = i;
    }
    if (at == null) {
      LightPuzzle.solve(
        side,
        cells,
        deep: true,
        onStep: (cell, _) {
          at = cell;
          return true;
        },
      );
    }
    if (at case final cell?) {
      cells[cell] = puzzle.solution[cell];
      hints++;
    }
    return at;
  }

  double performance(Duration time, Difficulty difficulty) {
    final par = const [90, 200, 260, 480][difficulty.index];
    return (1.15 - 0.3 * time.inSeconds / par - 0.1 * hints).clamp(0.3, 1.0);
  }

  Map<String, dynamic> toJson() => {
    'side': side,
    'givens': puzzle.givens,
    'solution': puzzle.solution,
    'cells': cells,
    'hints': hints,
  };
}
