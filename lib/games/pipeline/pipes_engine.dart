import 'dart:math';

import '../game_definition.dart';

/// Openings are bits: 1 up, 2 right, 4 down, 8 left.
int turned(int pipe) => (pipe << 1 | pipe >> 3) & 15;

/// Turn the pieces until water from the tap reaches every one and nothing
/// leaks.
class PipesGame {
  PipesGame(Difficulty difficulty, int seed)
    : columns = const [5, 6, 7, 8][difficulty.index],
      rows = const [6, 8, 10, 12][difficulty.index] {
    final random = Random(seed);
    source = rows ~/ 2 * columns + columns ~/ 2;
    final solved = List.filled(columns * rows, 0);
    // A random tree that reaches every square.
    final seen = {source};
    final edge = [source];
    while (edge.isNotEmpty) {
      // Mostly from the newest square, for long winding runs.
      final i = random.nextInt(4) == 0
          ? random.nextInt(edge.length)
          : edge.length - 1;
      final at = edge[i];
      final ways = [
        for (var d = 0; d < 4; d++)
          if (neighbour(at, d) case final n? when !seen.contains(n)) d,
      ];
      // A cross would need no turning, so three ways is the most.
      if (ways.isEmpty || _bits(solved[at]) == 3) {
        edge.removeAt(i);
        continue;
      }
      final d = ways[random.nextInt(ways.length)];
      final n = neighbour(at, d)!;
      solved[at] |= 1 << d;
      solved[n] |= 1 << ((d + 2) % 4);
      seen.add(n);
      edge.add(n);
    }
    complete = seen.length == solved.length;
    pipes = List.of(solved);
    for (var i = 0; i < pipes.length; i++) {
      for (var n = random.nextInt(4); n > 0; n--) {
        pipes[i] = turned(pipes[i]);
      }
    }
    fewest = [
      for (var i = 0; i < pipes.length; i++) _turnsBetween(pipes[i], solved[i]),
    ].fold(0, (a, b) => a + b);
  }

  /// Retries until the tree covers the whole board and needs turning.
  factory PipesGame.deal(Difficulty difficulty, int seed) {
    for (var s = seed; ; s++) {
      final g = PipesGame(difficulty, s);
      if (g.complete && !g.solved) return g;
    }
  }

  PipesGame.fromJson(Map<String, dynamic> json)
    : columns = json['columns'] as int,
      rows = json['rows'] as int,
      complete = true {
    source = json['source'] as int;
    pipes = List.of((json['pipes'] as List).cast<int>());
    fewest = json['fewest'] as int;
    turns = json['turns'] as int;
  }

  final int columns;
  final int rows;
  late final int source;
  late final List<int> pipes;
  late final int fewest;
  late final bool complete;
  int turns = 0;

  static int _bits(int v) => (v & 1) + (v >> 1 & 1) + (v >> 2 & 1) + (v >> 3);

  static int _turnsBetween(int from, int to) {
    var n = 0;
    while (from != to) {
      from = turned(from);
      n++;
    }
    return n;
  }

  int? neighbour(int at, int direction) {
    final (x, y) = (at % columns, at ~/ columns);
    return switch (direction) {
      0 => y > 0 ? at - columns : null,
      1 => x < columns - 1 ? at + 1 : null,
      2 => y < rows - 1 ? at + columns : null,
      _ => x > 0 ? at - 1 : null,
    };
  }

  /// Squares the water reaches.
  Set<int> get wet {
    final out = {source};
    final queue = [source];
    while (queue.isNotEmpty) {
      final at = queue.removeLast();
      for (var d = 0; d < 4; d++) {
        if (pipes[at] & 1 << d == 0) continue;
        final n = neighbour(at, d);
        if (n != null && pipes[n] & 1 << (d + 2) % 4 != 0 && out.add(n)) {
          queue.add(n);
        }
      }
    }
    return out;
  }

  // A tree has one join fewer than squares, so once all are reached there is
  // no opening left over to leak.
  bool get solved => wet.length == pipes.length;

  void turn(int at) {
    pipes[at] = turned(pipes[at]);
    turns++;
  }

  double performance(Duration time, Difficulty d) {
    final par = const [60, 120, 240, 420][d.index];
    final over = (time.inSeconds / par - 1).clamp(0.0, 2.0);
    final spare = (turns / max(fewest, 1) - 1.25).clamp(0.0, 2.0);
    return (1 - 0.2 * over - 0.15 * spare).clamp(0.2, 1.0);
  }

  Map<String, dynamic> toJson() => {
    'columns': columns,
    'rows': rows,
    'source': source,
    'pipes': pipes,
    'fewest': fewest,
    'turns': turns,
  };
}
