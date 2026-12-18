import 'dart:math';

import '../game_definition.dart';

enum Slide { left, right, up, down }

class MergeTile {
  const MergeTile(this.id, this.value, this.cell);

  /// Stable while the tile lives, so the board can animate it.
  final int id;
  final int value;
  final int cell;
}

class _Snapshot {
  const _Snapshot(this.cells, this.score);
  final List<int> cells;
  final int score;
}

/// Slide, merge, reach the target. Every new tile depends only on the seed
/// and the move number, so a continued game unfolds as it would have.
class MergeGame {
  MergeGame(this.difficulty, this.seed) {
    _spawn();
    _spawn();
  }

  MergeGame.fromJson(this.difficulty, this.seed, Map<String, dynamic> json) {
    _load((json['cells'] as List).cast<int>());
    score = json['score'] as int;
    moves = json['moves'] as int;
    undosLeft = json['undos'] as int;
    _spawned = json['spawned'] as int;
  }

  static const side = 4;
  static const undos = 3;

  final Difficulty difficulty;
  final int seed;

  List<MergeTile> tiles = [];

  /// Tiles swallowed by the last move, kept one move so they can slide home.
  List<MergeTile> absorbed = [];
  final Set<int> fresh = {};
  int score = 0;
  int moves = 0;
  int undosLeft = undos;
  int _spawned = 0;
  int _nextId = 0;
  _Snapshot? _before;

  int get target => const [256, 512, 1024, 2048][difficulty.index];
  int get best => tiles.fold(0, (m, t) => max(m, t.value));
  bool get won => best >= target;
  bool get canUndo => undosLeft > 0 && _before != null;

  List<int> get cells {
    final out = List.filled(side * side, 0);
    for (final t in tiles) {
      out[t.cell] = t.value;
    }
    return out;
  }

  bool get isStuck {
    final c = cells;
    for (var i = 0; i < c.length; i++) {
      if (c[i] == 0) return false;
      if (i % side < side - 1 && c[i] == c[i + 1]) return false;
      if (i + side < c.length && c[i] == c[i + side]) return false;
    }
    return true;
  }

  /// How little is left lying around when the target appears.
  double get performance {
    if (!won) return 0.45 * log(max(best, 2)) / log(target);
    final total = tiles.fold(0, (s, t) => s + t.value);
    final spare = (total - target) / target;
    return (1 - spare * 0.9 - 0.08 * (undos - undosLeft)).clamp(0.5, 1.0);
  }

  void _load(List<int> values) {
    fresh.clear();
    absorbed = [];
    tiles = [
      for (final (i, v) in values.indexed)
        if (v != 0) MergeTile(_nextId++, v, i),
    ];
  }

  void _spawn() {
    final c = cells;
    final free = [
      for (var i = 0; i < c.length; i++)
        if (c[i] == 0) i,
    ];
    if (free.isEmpty) return;
    final random = Random(seed ^ (_spawned++ * 7919));
    final tile = MergeTile(
      _nextId++,
      random.nextInt(10) == 0 ? 4 : 2,
      free[random.nextInt(free.length)],
    );
    tiles.add(tile);
    fresh.add(tile.id);
  }

  /// Returns the points gained, or null if nothing could move.
  int? slide(Slide direction) {
    final byCell = {for (final t in tiles) t.cell: t};
    final next = <MergeTile>[];
    final gone = <MergeTile>[];
    final merged = <int>{};
    var gained = 0;
    var moved = false;

    for (var line = 0; line < side; line++) {
      final path = [
        for (var i = 0; i < side; i++)
          switch (direction) {
            Slide.left => line * side + i,
            Slide.right => line * side + side - 1 - i,
            Slide.up => i * side + line,
            Slide.down => (side - 1 - i) * side + line,
          },
      ];
      var at = 0;
      MergeTile? open;
      for (final cell in path) {
        final tile = byCell[cell];
        if (tile == null) continue;
        if (open != null && open.value == tile.value) {
          next.remove(open);
          final home = open.cell;
          next.add(MergeTile(open.id, tile.value * 2, home));
          gone.add(MergeTile(tile.id, tile.value, home));
          merged.add(open.id);
          gained += tile.value * 2;
          moved = true;
          open = null;
          continue;
        }
        final placed = MergeTile(tile.id, tile.value, path[at++]);
        if (placed.cell != cell) moved = true;
        next.add(placed);
        open = placed;
      }
    }
    if (!moved) return null;

    _before = _Snapshot(cells, score);
    tiles = next;
    absorbed = gone;
    fresh.clear();
    score += gained;
    moves++;
    if (!won) _spawn();
    return gained;
  }

  void undo() {
    final before = _before;
    if (before == null || undosLeft == 0) return;
    _load(before.cells);
    score = before.score;
    undosLeft--;
    _before = null;
  }

  Map<String, dynamic> toJson() => {
    'cells': cells,
    'score': score,
    'moves': moves,
    'undos': undosLeft,
    'spawned': _spawned,
  };
}
