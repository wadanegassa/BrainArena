import 'dart:math';

import '../game_definition.dart';

int rowOf(int cell) => cell ~/ 9;
int colOf(int cell) => cell % 9;
int boxOf(int cell) => rowOf(cell) ~/ 3 * 3 + colOf(cell) ~/ 3;

/// Rows 0-8, columns 9-17, boxes 18-26.
final List<List<int>> units = [
  for (var r = 0; r < 9; r++) [for (var c = 0; c < 9; c++) r * 9 + c],
  for (var c = 0; c < 9; c++) [for (var r = 0; r < 9; r++) r * 9 + c],
  for (var b = 0; b < 9; b++)
    [for (var i = 0; i < 9; i++) (b ~/ 3 * 3 + i ~/ 3) * 9 + b % 3 * 3 + i % 3],
];

final List<Set<int>> peers = [
  for (var cell = 0; cell < 81; cell++)
    {
      for (final u in units)
        if (u.contains(cell)) ...u,
    }..remove(cell),
];

String unitName(int unit) => switch (unit) {
  < 9 => 'row ${unit + 1}',
  < 18 => 'column ${unit - 8}',
  _ => 'box ${unit - 17}',
};

/// Counts solutions up to [limit], optionally filling [out] with the first.
int countSolutions(
  List<int> grid, {
  int limit = 2,
  List<int>? out,
  Random? random,
}) {
  final g = List.of(grid);
  final rows = List.filled(9, 0);
  final cols = List.filled(9, 0);
  final boxes = List.filled(9, 0);
  for (var i = 0; i < 81; i++) {
    if (g[i] == 0) continue;
    final bit = 1 << g[i];
    if ((rows[rowOf(i)] | cols[colOf(i)] | boxes[boxOf(i)]) & bit != 0) {
      return 0;
    }
    rows[rowOf(i)] |= bit;
    cols[colOf(i)] |= bit;
    boxes[boxOf(i)] |= bit;
  }
  var found = 0;

  void search() {
    var cell = -1;
    var free = 0;
    var fewest = 10;
    for (var i = 0; i < 81 && fewest > 1; i++) {
      if (g[i] != 0) continue;
      final mask = 0x3fe & ~(rows[rowOf(i)] | cols[colOf(i)] | boxes[boxOf(i)]);
      final n = _bits(mask);
      if (n < fewest) {
        fewest = n;
        cell = i;
        free = mask;
      }
    }
    if (cell < 0) {
      if (found == 0) out?.setAll(0, g);
      found++;
      return;
    }
    final digits = [
      for (var d = 1; d <= 9; d++)
        if (free & (1 << d) != 0) d,
    ];
    if (random != null) digits.shuffle(random);
    for (final d in digits) {
      final bit = 1 << d;
      g[cell] = d;
      rows[rowOf(cell)] |= bit;
      cols[colOf(cell)] |= bit;
      boxes[boxOf(cell)] |= bit;
      search();
      g[cell] = 0;
      rows[rowOf(cell)] ^= bit;
      cols[colOf(cell)] ^= bit;
      boxes[boxOf(cell)] ^= bit;
      if (found >= limit) return;
    }
  }

  search();
  return found;
}

int _bits(int mask) {
  var n = 0;
  for (var m = mask; m != 0; m &= m - 1) {
    n++;
  }
  return n;
}

/// The next digit a person could place, and why.
class SudokuDeduction {
  const SudokuDeduction(this.cell, this.digit, this.reason, this.focus);
  final int cell;
  final int digit;
  final String reason;

  /// Cells worth looking at.
  final Set<int> focus;
}

/// Solves the way people do, which is what makes difficulty and hints honest.
class HumanSolver {
  HumanSolver(List<int> grid)
    : grid = List.of(grid),
      notes = List.filled(81, 0) {
    for (var i = 0; i < 81; i++) {
      if (grid[i] != 0) continue;
      var mask = 0x3fe;
      for (final p in peers[i]) {
        mask &= ~(1 << grid[p]);
      }
      notes[i] = mask;
    }
  }

  final List<int> grid;

  /// Candidate bitmask per empty cell.
  final List<int> notes;

  void place(int cell, int digit) {
    grid[cell] = digit;
    notes[cell] = 0;
    for (final p in peers[cell]) {
      notes[p] &= ~(1 << digit);
    }
  }

  SudokuDeduction? nextSingle() {
    // Boxes first: they are the easiest to see.
    for (final u in [
      ...Iterable.generate(9, (i) => i + 18),
      ...Iterable.generate(18),
    ]) {
      for (var d = 1; d <= 9; d++) {
        final spots = _spots(u, d);
        if (spots.length == 1) {
          return SudokuDeduction(
            spots.single,
            d,
            'In ${unitName(u)}, this is the only cell left that can take a $d.',
            units[u].toSet(),
          );
        }
      }
    }
    for (var i = 0; i < 81; i++) {
      if (_bits(notes[i]) == 1) {
        final d = notes[i].bitLength - 1;
        return SudokuDeduction(
          i,
          d,
          'Every other digit already appears in this row, column or box. '
          'Only $d fits.',
          {
            for (final p in peers[i])
              if (grid[p] != 0) p,
          },
        );
      }
    }
    return null;
  }

  List<int> _spots(int unit, int digit) => [
    for (final i in units[unit])
      if (notes[i] & (1 << digit) != 0) i,
  ];

  /// Removes candidates with one harder pattern. Returns what it saw.
  String? eliminate() => _locked() ?? _nakedPair() ?? _hiddenPair();

  bool _strike(Iterable<int> cells, int mask) {
    var changed = false;
    for (final i in cells) {
      if (notes[i] & mask != 0) {
        notes[i] &= ~mask;
        changed = true;
      }
    }
    return changed;
  }

  String? _locked() {
    for (var u = 0; u < 27; u++) {
      for (var d = 1; d <= 9; d++) {
        final spots = _spots(u, d);
        if (spots.length < 2 || spots.length > 3) continue;
        for (var v = 0; v < 27; v++) {
          if (v == u || !spots.every(units[v].contains)) continue;
          if (_strike(units[v].where((i) => !spots.contains(i)), 1 << d)) {
            return 'The ${d}s in ${unitName(u)} all sit in ${unitName(v)}, '
                'so no other cell in ${unitName(v)} can be $d.';
          }
        }
      }
    }
    return null;
  }

  String? _nakedPair() {
    for (var u = 0; u < 27; u++) {
      final twos = units[u].where((i) => _bits(notes[i]) == 2).toList();
      for (var a = 0; a < twos.length; a++) {
        for (var b = a + 1; b < twos.length; b++) {
          final mask = notes[twos[a]];
          if (mask != notes[twos[b]]) continue;
          final others = units[u].where((i) => i != twos[a] && i != twos[b]);
          if (_strike(others, mask)) {
            final (x, y) = _pair(mask);
            return 'Two cells in ${unitName(u)} can only be $x or $y, '
                'so neither digit fits anywhere else there.';
          }
        }
      }
    }
    return null;
  }

  String? _hiddenPair() {
    for (var u = 0; u < 27; u++) {
      for (var x = 1; x <= 8; x++) {
        final spots = _spots(u, x);
        if (spots.length != 2) continue;
        for (var y = x + 1; y <= 9; y++) {
          final other = _spots(u, y);
          if (other.length != 2 || !other.every(spots.contains)) continue;
          if (_strike(spots, 0x3fe & ~(1 << x | 1 << y))) {
            return 'In ${unitName(u)}, $x and $y share the same two cells, '
                'so nothing else can go in them.';
          }
        }
      }
    }
    return null;
  }

  static (int, int) _pair(int mask) {
    final high = mask.bitLength - 1;
    return ((mask ^ (1 << high)).bitLength - 1, high);
  }

  /// The next placeable digit, working through harder patterns if needed.
  SudokuDeduction? deduce() {
    final seen = <String>[];
    while (true) {
      if (nextSingle() case final step?) {
        if (seen.isEmpty) return step;
        return SudokuDeduction(
          step.cell,
          step.digit,
          '${seen.last} That leaves this cell as ${step.digit}.',
          step.focus,
        );
      }
      final pattern = eliminate();
      if (pattern == null) return null;
      seen.add(pattern);
    }
  }
}

/// Grades a puzzle by the hardest pattern a person needs. Master puzzles need
/// more than singles, locked digits and pairs.
Difficulty gradeSudoku(List<int> puzzle) {
  final solver = HumanSolver(puzzle);
  var needsPatterns = false;
  while (solver.grid.contains(0)) {
    if (solver.nextSingle() case final step?) {
      solver.place(step.cell, step.digit);
    } else if (solver.eliminate() != null) {
      needsPatterns = true;
    } else {
      return Difficulty.master;
    }
  }
  if (needsPatterns) return Difficulty.hard;
  final clues = puzzle.where((d) => d != 0).length;
  return clues >= 36 ? Difficulty.easy : Difficulty.medium;
}

class SudokuPuzzle {
  const SudokuPuzzle(this.givens, this.solution);
  final List<int> givens;
  final List<int> solution;

  /// Deterministic for a seed. Attempts are counted, not timed, so a slow
  /// phone gets the same daily puzzle as a fast one.
  factory SudokuPuzzle.generate(Difficulty difficulty, int seed) {
    final random = Random(seed);
    SudokuPuzzle? closest;
    var closestGap = 99;
    for (var attempt = 0; attempt < 80; attempt++) {
      final p = _dig(difficulty, random);
      final gap = (gradeSudoku(p.givens).index - difficulty.index).abs();
      if (gap == 0) return p;
      if (gap < closestGap) {
        closest = p;
        closestGap = gap;
      }
    }
    return closest!;
  }

  static SudokuPuzzle _dig(Difficulty difficulty, Random random) {
    final solution = List.filled(81, 0);
    countSolutions(List.filled(81, 0), limit: 1, out: solution, random: random);
    final target = switch (difficulty) {
      Difficulty.easy => 40,
      Difficulty.medium => 32,
      Difficulty.hard => 26,
      Difficulty.master => 22,
    };
    final g = List.of(solution);
    var clues = 81;
    // Cells come out in rotational pairs, the way hand-set puzzles look.
    final order = List.generate(41, (i) => i)..shuffle(random);
    for (final i in order) {
      if (clues <= target) break;
      final j = 80 - i;
      final (a, b) = (g[i], g[j]);
      g[i] = 0;
      g[j] = 0;
      if (countSolutions(g) == 1) {
        clues -= i == j ? 1 : 2;
      } else {
        g[i] = a;
        g[j] = b;
      }
    }
    return SudokuPuzzle(List.unmodifiable(g), List.unmodifiable(solution));
  }
}

/// A game in progress.
class SudokuGame {
  SudokuGame(this.puzzle)
    : values = List.of(puzzle.givens),
      notes = List.filled(81, 0);

  final SudokuPuzzle puzzle;
  final List<int> values;

  /// Pencil marks as bitmasks.
  final List<int> notes;
  int hints = 0;
  final List<(List<int>, List<int>)> _undo = [];

  bool get canUndo => _undo.isNotEmpty;
  bool isGiven(int cell) => puzzle.givens[cell] != 0;
  bool get isSolved {
    for (var i = 0; i < 81; i++) {
      if (values[i] != puzzle.solution[i]) return false;
    }
    return true;
  }

  int remaining(int digit) => 9 - values.where((v) => v == digit).length;

  /// Cells breaking the rules: a digit repeated in a row, column or box.
  Set<int> get conflicts => {
    for (var i = 0; i < 81; i++)
      if (values[i] != 0 && peers[i].any((p) => values[p] == values[i])) i,
  };

  void _remember() {
    _undo.add((List.of(values), List.of(notes)));
    if (_undo.length > 200) _undo.removeAt(0);
  }

  void undo() {
    if (_undo.isEmpty) return;
    final (v, n) = _undo.removeLast();
    values.setAll(0, v);
    notes.setAll(0, n);
  }

  /// Entering the digit already there clears it.
  void enter(int cell, int digit) {
    if (isGiven(cell)) return;
    _remember();
    if (values[cell] == digit) {
      values[cell] = 0;
      return;
    }
    values[cell] = digit;
    notes[cell] = 0;
    for (final p in peers[cell]) {
      notes[p] &= ~(1 << digit);
    }
  }

  void toggleNote(int cell, int digit) {
    if (isGiven(cell) || values[cell] != 0) return;
    _remember();
    notes[cell] ^= 1 << digit;
  }

  void erase(int cell) {
    if (isGiven(cell) || (values[cell] == 0 && notes[cell] == 0)) return;
    _remember();
    values[cell] = 0;
    notes[cell] = 0;
  }

  /// A mistake comes first: no deduction is sound until it is gone.
  SudokuHint? hint() {
    for (var i = 0; i < 81; i++) {
      if (values[i] != 0 && values[i] != puzzle.solution[i]) {
        return SudokuHint(
          cell: i,
          digit: 0,
          text: "This ${values[i]} isn't right. Clear it before going on.",
          focus: {i},
        );
      }
    }
    if (isSolved) return null;
    if (HumanSolver(values).deduce() case final d?) {
      return SudokuHint(
        cell: d.cell,
        digit: d.digit,
        text: d.reason,
        focus: {...d.focus, d.cell},
      );
    }
    final cell = [
      for (var i = 0; i < 81; i++)
        if (values[i] == 0) i,
    ].first;
    return SudokuHint(
      cell: cell,
      digit: puzzle.solution[cell],
      text:
          'No simple pattern opens the board here; it takes a longer chain. '
          'This cell is ${puzzle.solution[cell]}.',
      focus: {cell},
    );
  }

  Map<String, dynamic> toJson() => {
    'givens': puzzle.givens,
    'solution': puzzle.solution,
    'values': values,
    'notes': notes,
    'hints': hints,
  };

  factory SudokuGame.fromJson(Map<String, dynamic> json) {
    List<int> cells(String key) => (json[key] as List).cast<int>().toList();
    return SudokuGame(SudokuPuzzle(cells('givens'), cells('solution')))
      ..values.setAll(0, cells('values'))
      ..notes.setAll(0, cells('notes'))
      ..hints = json['hints'] as int;
  }
}

class SudokuHint {
  const SudokuHint({
    required this.cell,
    required this.digit,
    required this.text,
    required this.focus,
  });

  final int cell;

  /// The digit to place, or 0 to clear a mistake.
  final int digit;
  final String text;
  final Set<int> focus;
}
