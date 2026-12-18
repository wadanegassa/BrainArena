import 'dart:math';

import '../game_definition.dart';

/// Runs of filled cells, e.g. `[2, 1]`; empty for a blank line.
List<int> runsOf(Iterable<bool> line) {
  final out = <int>[];
  var n = 0;
  for (final filled in line) {
    if (filled) {
      n++;
    } else if (n > 0) {
      out.add(n);
      n = 0;
    }
  }
  if (n > 0) out.add(n);
  return out;
}

/// What a line's clue proves given what is known (null is unknown). Returns
/// null if the clue cannot be met.
List<bool?>? solveLine(List<int> runs, List<bool?> known) {
  final n = known.length;
  final canFill = List.filled(n, false);
  final canEmpty = List.filled(n, false);
  final memo = <(int, int), bool>{};

  bool fit(int at, int run) => memo[(at, run)] ??= () {
    if (at >= n) return run == runs.length;
    var ok = false;
    if (known[at] != true && fit(at + 1, run)) {
      canEmpty[at] = true;
      ok = true;
    }
    if (run < runs.length) {
      final end = at + runs[run];
      var room = end <= n && (end == n || known[end] != true);
      for (var i = at; room && i < end; i++) {
        if (known[i] == false) room = false;
      }
      if (room && fit(min(end + 1, n), run + 1)) {
        for (var i = at; i < end; i++) {
          canFill[i] = true;
        }
        if (end < n) canEmpty[end] = true;
        ok = true;
      }
    }
    return ok;
  }();

  if (!fit(0, 0)) return null;
  return [
    for (var i = 0; i < n; i++)
      if (canFill[i] && canEmpty[i]) null else canFill[i],
  ];
}

class Picture {
  Picture(this.side, this.cells);

  final int side;
  final List<bool> cells;

  late final List<List<int>> rows = [
    for (var y = 0; y < side; y++)
      runsOf([for (var x = 0; x < side; x++) cells[y * side + x]]),
  ];
  late final List<List<int>> columns = [
    for (var x = 0; x < side; x++)
      runsOf([for (var y = 0; y < side; y++) cells[y * side + x]]),
  ];

  /// Deals pictures until one falls to line-by-line logic, so nobody has to
  /// guess.
  factory Picture.generate(Difficulty difficulty, int seed) {
    final random = Random(seed);
    final side = const [5, 7, 9, 11][difficulty.index];
    while (true) {
      final half = (side + 1) ~/ 2;
      final cells = List.filled(side * side, false);
      for (var y = 0; y < side; y++) {
        for (var x = 0; x < half; x++) {
          // Cells lean towards their neighbours, which makes shapes rather
          // than noise.
          var p = 0.55;
          if (x > 0) p += cells[y * side + x - 1] ? 0.13 : -0.13;
          if (y > 0) p += cells[(y - 1) * side + x] ? 0.13 : -0.13;
          final on = random.nextDouble() < p;
          cells[y * side + x] = on;
          // Mostly mirrored, with a few breaks.
          cells[y * side + side - 1 - x] = random.nextInt(12) == 0 ? !on : on;
        }
      }
      final picture = Picture(side, cells);
      if (picture.rows.any((r) => r.isEmpty) ||
          picture.columns.any((c) => c.isEmpty)) {
        continue;
      }
      if (picture.isInteresting &&
          picture
              .deduce(List.filled(side * side, null))
              .every((c) => c != null)) {
        return picture;
      }
    }
  }

  /// Neither a near-solid block nor nearly empty, and with enough broken
  /// lines to have something to work out.
  bool get isInteresting {
    final filled = cells.where((c) => c).length / cells.length;
    final clues = [...rows, ...columns];
    final solid = clues.where((c) => c.first == side).length;
    final broken = clues.where((c) => c.length > 1).length;
    return filled > 0.42 &&
        filled < 0.7 &&
        solid <= side ~/ 4 &&
        broken >= side * 0.6;
  }

  /// Everything that follows from [known], line by line.
  List<bool?> deduce(List<bool?> known) {
    final out = List.of(known);
    var moved = true;
    while (moved) {
      moved = false;
      for (var line = 0; line < side * 2; line++) {
        final cells = [
          for (var i = 0; i < side; i++)
            line < side ? line * side + i : i * side + line - side,
        ];
        final solved = solveLine(
          line < side ? rows[line] : columns[line - side],
          [for (final c in cells) out[c]],
        );
        if (solved == null) continue;
        for (final (i, c) in cells.indexed) {
          if (out[c] == null && solved[i] != null) {
            out[c] = solved[i];
            moved = true;
          }
        }
      }
    }
    return out;
  }
}

class PictureGame {
  PictureGame(this.picture);

  PictureGame.fromJson(Map<String, dynamic> json)
    : picture = Picture(
        json['side'] as int,
        (json['cells'] as List).cast<bool>(),
      ) {
    marks.setAll(0, (json['marks'] as List).cast<bool?>());
    misses = json['misses'] as int;
    hints = json['hints'] as int;
  }

  static const lives = 3;

  final Picture picture;

  /// True is filled, false is crossed, null is open.
  late final List<bool?> marks = List.filled(picture.cells.length, null);
  int misses = 0;
  int hints = 0;

  bool get lost => misses >= lives;
  bool get solved {
    for (final (i, on) in picture.cells.indexed) {
      if (on && marks[i] != true) return false;
    }
    return true;
  }

  /// Fills a cell. A wrong fill costs a life and becomes a cross.
  bool fill(int cell) {
    if (marks[cell] == true) return true;
    if (picture.cells[cell]) {
      marks[cell] = true;
      return true;
    }
    marks[cell] = false;
    misses++;
    return false;
  }

  void cross(int cell, {required bool on}) {
    if (marks[cell] != true) marks[cell] = on ? false : null;
  }

  /// Fills a cell that can be worked out from what is on the board.
  int? hint() {
    final known = [
      for (final (i, m) in marks.indexed)
        m == null || m == picture.cells[i] ? m : null,
    ];
    for (var line = 0; line < picture.side * 2; line++) {
      final side = picture.side;
      final cells = [
        for (var i = 0; i < side; i++)
          line < side ? line * side + i : i * side + line - side,
      ];
      final out = solveLine(
        line < side ? picture.rows[line] : picture.columns[line - side],
        [for (final c in cells) known[c]],
      )!;
      for (final (i, c) in cells.indexed) {
        if (out[i] == true && marks[c] != true) {
          marks[c] = true;
          hints++;
          return c;
        }
      }
    }
    for (final (i, on) in picture.cells.indexed) {
      if (on && marks[i] != true) {
        marks[i] = true;
        hints++;
        return i;
      }
    }
    return null;
  }

  double performance(Duration time, Difficulty d) {
    if (!solved) {
      final filled = marks.where((m) => m == true).length;
      return 0.4 * filled / picture.cells.where((c) => c).length;
    }
    final par = const [60, 240, 480, 840][d.index];
    final over = (time.inSeconds / par - 1).clamp(0.0, 2.0);
    return (1 - 0.15 * misses - 0.06 * hints - 0.2 * over).clamp(0.2, 1.0);
  }

  Map<String, dynamic> toJson() => {
    'side': picture.side,
    'cells': picture.cells,
    'marks': marks,
    'misses': misses,
    'hints': hints,
  };
}
