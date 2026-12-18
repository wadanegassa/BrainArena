import 'dart:math';

import '../game_definition.dart';

enum Heading {
  up(0, -1),
  right(1, 0),
  down(0, 1),
  left(-1, 0);

  const Heading(this.dx, this.dy);
  final int dx;
  final int dy;

  Heading get opposite => values[(index + 2) % 4];
}

/// `/` or `\`.
enum Mirror {
  rising,
  falling;

  Heading deflect(Heading h) => switch ((this, h)) {
    (rising, Heading.right) => Heading.up,
    (rising, Heading.up) => Heading.right,
    (rising, Heading.left) => Heading.down,
    (rising, Heading.down) => Heading.left,
    (falling, Heading.right) => Heading.down,
    (falling, Heading.down) => Heading.right,
    (falling, Heading.left) => Heading.up,
    (falling, Heading.up) => Heading.left,
  };
}

/// A gap in the wall, on [side], [index] cells from the top or left.
typedef Gate = ({Heading side, int index});
typedef Cell = ({int x, int y});

class Shot {
  const Shot(this.path, this.bounces, this.exit);

  /// Every cell visited, in order.
  final List<Cell> path;

  /// Indexes into [path] where the ball hits a mirror.
  final List<int> bounces;
  final Gate exit;
}

class RicochetBoard {
  RicochetBoard({
    required this.size,
    required this.mirrors,
    required this.entry,
  });

  final int size;
  final Map<Cell, Mirror> mirrors;
  final Gate entry;
  late final Shot shot = trace(entry);

  List<Gate> get gates => [
    for (final side in Heading.values)
      for (var i = 0; i < size; i++) (side: side, index: i),
  ];

  static Cell insideCell(Gate g, int size) => switch (g.side) {
    Heading.up => (x: g.index, y: 0),
    Heading.down => (x: g.index, y: size - 1),
    Heading.left => (x: 0, y: g.index),
    Heading.right => (x: size - 1, y: g.index),
  };

  Shot trace(Gate from) {
    var cell = insideCell(from, size);
    var heading = from.side.opposite;
    final path = <Cell>[];
    final bounces = <int>[];
    // Reflections are reversible, so a ball that came in must get out.
    while (cell.x >= 0 && cell.x < size && cell.y >= 0 && cell.y < size) {
      path.add(cell);
      if (mirrors[cell] case final mirror?) {
        heading = mirror.deflect(heading);
        bounces.add(path.length - 1);
      }
      cell = (x: cell.x + heading.dx, y: cell.y + heading.dy);
    }
    final exit = (
      side: heading,
      index: heading.dx == 0 ? path.last.x : path.last.y,
    );
    return Shot(path, bounces, exit);
  }

  factory RicochetBoard.random(
    Random random, {
    required int size,
    required int mirrors,
    required int minBounces,
    required int maxBounces,
  }) {
    RicochetBoard? closest;
    var closestGap = 1 << 20;
    for (var attempt = 0; attempt < 300; attempt++) {
      final cells = [
        for (var y = 0; y < size; y++)
          for (var x = 0; x < size; x++) (x: x, y: y),
      ]..shuffle(random);
      final board = RicochetBoard(
        size: size,
        mirrors: {
          for (final c in cells.take(mirrors))
            c: random.nextBool() ? Mirror.rising : Mirror.falling,
        },
        entry: (
          side: Heading.values[random.nextInt(4)],
          index: random.nextInt(size),
        ),
      );
      final n = board.shot.bounces.length;
      final gap = n < minBounces
          ? minBounces - n
          : n > maxBounces
          ? n - maxBounces
          : 0;
      if (gap == 0) return board;
      if (gap < closestGap) {
        closest = board;
        closestGap = gap;
      }
    }
    return closest!;
  }
}

/// What one round asks for.
class RicochetRound {
  const RicochetRound({
    required this.size,
    required this.mirrors,
    required this.minBounces,
    required this.maxBounces,
    required this.limit,
    this.study,
  });

  final int size;
  final int mirrors;
  final int minBounces;
  final int maxBounces;

  /// Time to answer.
  final Duration limit;

  /// On Master the mirrors are only visible this long.
  final Duration? study;

  static const count = 10;

  factory RicochetRound.at(Difficulty d, int round) {
    final late = round >= count ~/ 2;
    return switch (d) {
      Difficulty.easy => RicochetRound(
        size: late ? 5 : 4,
        mirrors: late ? 6 : 4,
        minBounces: late ? 2 : 1,
        maxBounces: late ? 3 : 2,
        limit: const Duration(seconds: 20),
      ),
      Difficulty.medium => RicochetRound(
        size: late ? 6 : 5,
        mirrors: late ? 11 : 8,
        minBounces: late ? 4 : 3,
        maxBounces: late ? 6 : 4,
        limit: const Duration(seconds: 16),
      ),
      Difficulty.hard => RicochetRound(
        size: 6,
        mirrors: late ? 16 : 13,
        minBounces: late ? 6 : 5,
        maxBounces: late ? 10 : 7,
        limit: const Duration(seconds: 14),
      ),
      Difficulty.master => RicochetRound(
        size: late ? 6 : 5,
        mirrors: late ? 9 : 7,
        minBounces: late ? 4 : 3,
        maxBounces: late ? 6 : 5,
        limit: const Duration(seconds: 16),
        study: const Duration(seconds: 5),
      ),
    };
  }
}

/// Points for a correct call: the shot, its bounces, and quickness.
int ricochetPoints({required int bounces, required double timeLeft}) =>
    100 + 25 * bounces + (100 * timeLeft.clamp(0.0, 1.0)).round();
