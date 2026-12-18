import 'dart:math';

import '../game_definition.dart';

class SlideGame {
  /// Shuffled by legal moves, so it can always be put back.
  SlideGame(Difficulty difficulty, int seed)
    : side = const [3, 4, 5, 6][difficulty.index] {
    tiles = List.generate(side * side, (i) => (i + 1) % (side * side));
    final random = Random(seed);
    var last = -1;
    do {
      for (var i = 0; i < side * side * side * 12; i++) {
        final gap = this.gap;
        final options = [
          for (final n in _around(gap))
            if (n != last) n,
        ];
        last = gap;
        _swap(options[random.nextInt(options.length)], gap);
      }
    } while (solved);
  }

  SlideGame.fromJson(Map<String, dynamic> json) : side = json['side'] as int {
    tiles = List.of((json['tiles'] as List).cast<int>());
    moves = json['moves'] as int;
  }

  final int side;

  /// Tile at each place; 0 is the gap.
  late final List<int> tiles;
  int moves = 0;

  int get gap => tiles.indexOf(0);
  bool get solved {
    for (var i = 0; i < tiles.length - 1; i++) {
      if (tiles[i] != i + 1) return false;
    }
    return true;
  }

  bool isHome(int place) => tiles[place] == place + 1;

  Iterable<int> _around(int p) sync* {
    if (p % side > 0) yield p - 1;
    if (p % side < side - 1) yield p + 1;
    if (p >= side) yield p - side;
    if (p < side * (side - 1)) yield p + side;
  }

  void _swap(int a, int b) {
    final t = tiles[a];
    tiles[a] = tiles[b];
    tiles[b] = t;
  }

  /// Pushes the tile at [place], and any between it and the gap, along.
  bool push(int place) {
    var gap = this.gap;
    if (place == gap) return false;
    final int step;
    if (place ~/ side == gap ~/ side) {
      step = place > gap ? 1 : -1;
    } else if (place % side == gap % side) {
      step = place > gap ? side : -side;
    } else {
      return false;
    }
    while (gap != place) {
      _swap(gap, gap + step);
      gap += step;
      moves++;
    }
    return true;
  }

  double performance(Duration time, Difficulty d) {
    final (par, steps) = const [
      (60, 40),
      (240, 160),
      (540, 380),
      (960, 700),
    ][d.index];
    final late = (time.inSeconds / par - 1).clamp(0.0, 2.0);
    final extra = (moves / steps - 1).clamp(0.0, 2.0);
    return (1 - 0.15 * late - 0.15 * extra).clamp(0.2, 1.0);
  }

  Map<String, dynamic> toJson() => {
    'side': side,
    'tiles': tiles,
    'moves': moves,
  };
}
