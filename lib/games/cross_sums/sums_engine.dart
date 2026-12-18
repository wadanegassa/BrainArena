import 'dart:math';

import '../game_definition.dart';

/// Strike out numbers until what is left adds up along every row and column.
class SumsPuzzle {
  SumsPuzzle(this.side, this.numbers, this.keep);

  final int side;
  final List<int> numbers;
  final List<bool> keep;

  late final List<int> rows = [
    for (var y = 0; y < side; y++)
      [
        for (var x = 0; x < side; x++)
          if (keep[y * side + x]) numbers[y * side + x],
      ].fold(0, (a, b) => a + b),
  ];
  late final List<int> columns = [
    for (var x = 0; x < side; x++)
      [
        for (var y = 0; y < side; y++)
          if (keep[y * side + x]) numbers[y * side + x],
      ].fold(0, (a, b) => a + b),
  ];

  factory SumsPuzzle.generate(Difficulty difficulty, int seed) {
    final random = Random(seed);
    final side = const [4, 5, 6, 7][difficulty.index];
    while (true) {
      final numbers = [
        for (var i = 0; i < side * side; i++) 1 + random.nextInt(9),
      ];
      final keep = [
        for (var i = 0; i < side * side; i++) random.nextInt(100) < 58,
      ];
      final puzzle = SumsPuzzle(side, numbers, keep);
      if (puzzle.rows.contains(0) || puzzle.columns.contains(0)) continue;
      if (puzzle.solutions(limit: 2) == 1) return puzzle;
    }
  }

  /// Counts ways to meet every total, up to [limit].
  int solutions({int limit = 2}) {
    final choices = [
      for (var y = 0; y < side; y++)
        [
          for (var mask = 0; mask < 1 << side; mask++)
            if (_sum(y, mask) == rows[y]) mask,
        ],
    ];
    // What each column can still collect from the rows below.
    final below = [
      for (var y = 0; y <= side; y++)
        [
          for (var x = 0; x < side; x++)
            [
              for (var r = y; r < side; r++) numbers[r * side + x],
            ].fold(0, (a, b) => a + b),
        ],
    ];
    var found = 0;
    void search(int y, List<int> left) {
      if (y == side) {
        if (left.every((v) => v == 0)) found++;
        return;
      }
      for (final mask in choices[y]) {
        final next = List.of(left);
        var ok = true;
        for (var x = 0; x < side; x++) {
          if (mask & (1 << x) != 0) next[x] -= numbers[y * side + x];
          if (next[x] < 0 || next[x] > below[y + 1][x]) {
            ok = false;
            break;
          }
        }
        if (ok) search(y + 1, next);
        if (found >= limit) return;
      }
    }

    search(0, columns);
    return found;
  }

  int _sum(int y, int mask) {
    var total = 0;
    for (var x = 0; x < side; x++) {
      if (mask & (1 << x) != 0) total += numbers[y * side + x];
    }
    return total;
  }
}

enum SumMark { open, struck, kept }

class SumsGame {
  SumsGame(this.puzzle);

  SumsGame.fromJson(Map<String, dynamic> json)
    : puzzle = SumsPuzzle(
        json['side'] as int,
        (json['numbers'] as List).cast<int>(),
        (json['keep'] as List).cast<bool>(),
      ) {
    for (final (i, m) in (json['marks'] as List).indexed) {
      marks[i] = SumMark.values[m as int];
    }
    hints = json['hints'] as int;
  }

  final SumsPuzzle puzzle;
  late final List<SumMark> marks = List.filled(
    puzzle.numbers.length,
    SumMark.open,
  );
  int hints = 0;

  int _total(Iterable<int> cells) => cells.fold(
    0,
    (s, c) => marks[c] == SumMark.struck ? s : s + puzzle.numbers[c],
  );

  Iterable<int> _row(int y) =>
      Iterable.generate(puzzle.side, (x) => y * puzzle.side + x);
  Iterable<int> _column(int x) =>
      Iterable.generate(puzzle.side, (y) => y * puzzle.side + x);

  /// What the row still adds up to, less what is struck out.
  int rowTotal(int y) => _total(_row(y));
  int columnTotal(int x) => _total(_column(x));

  bool get solved => Iterable.generate(puzzle.side).every(
    (i) => rowTotal(i) == puzzle.rows[i] && columnTotal(i) == puzzle.columns[i],
  );

  void cycle(int cell) => marks[cell] =
      SumMark.values[(marks[cell].index + 1) % SumMark.values.length];

  /// Corrects one wrong mark, or settles one open cell.
  int? hint() {
    bool wrong(int i) =>
        marks[i] != SumMark.open &&
        (marks[i] == SumMark.kept) != puzzle.keep[i];
    final all = List.generate(marks.length, (i) => i);
    final cell =
        all.where(wrong).firstOrNull ??
        all
            .where((i) => marks[i] == SumMark.open && !puzzle.keep[i])
            .firstOrNull;
    if (cell == null) return null;
    marks[cell] = puzzle.keep[cell] ? SumMark.kept : SumMark.struck;
    hints++;
    return cell;
  }

  double performance(Duration time, Difficulty d) {
    final par = const [75, 180, 360, 660][d.index];
    final over = (time.inSeconds / par - 1).clamp(0.0, 2.0);
    return (1 - 0.1 * hints - 0.25 * over).clamp(0.1, 1.0);
  }

  Map<String, dynamic> toJson() => {
    'side': puzzle.side,
    'numbers': puzzle.numbers,
    'keep': puzzle.keep,
    'marks': [for (final m in marks) m.index],
    'hints': hints,
  };
}
