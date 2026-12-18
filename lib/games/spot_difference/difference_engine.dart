import 'dart:math';

import '../game_definition.dart';

enum Mark { ball, ring, cone, block, bar, cross, dome, corner }

enum Tone { line, ball, shade }

class SceneItem {
  const SceneItem({
    required this.mark,
    required this.tone,
    required this.eighths,
    required this.scale,
    required this.dx,
    required this.dy,
  });

  final Mark mark;
  final Tone tone;

  /// Rotation in eighths of a turn.
  final int eighths;
  final double scale;

  /// Offset from the middle of its patch, as a fraction of the patch.
  final double dx;
  final double dy;

  SceneItem copyWith({
    Mark? mark,
    Tone? tone,
    int? eighths,
    double? scale,
    double? dx,
    double? dy,
  }) => SceneItem(
    mark: mark ?? this.mark,
    tone: tone ?? this.tone,
    eighths: eighths ?? this.eighths,
    scale: scale ?? this.scale,
    dx: dx ?? this.dx,
    dy: dy ?? this.dy,
  );
}

class ScenePair {
  const ScenePair(this.columns, this.rows, this.left, this.right, this.changed);

  final int columns;
  final int rows;

  /// One entry per patch, null where the court is empty.
  final List<SceneItem?> left;
  final List<SceneItem?> right;

  /// Patches that differ.
  final Set<int> changed;

  factory ScenePair.random(Random random, Difficulty difficulty) {
    final (columns, rows) = const [
      (4, 3),
      (5, 4),
      (6, 4),
      (6, 5),
    ][difficulty.index];
    T pick<T>(List<T> from) => from[random.nextInt(from.length)];
    double between(double a, double b) => a + random.nextDouble() * (b - a);

    final left = <SceneItem?>[
      for (var i = 0; i < columns * rows; i++)
        random.nextInt(7) == 0
            ? null
            : SceneItem(
                mark: pick(Mark.values),
                tone: pick(Tone.values),
                eighths: random.nextInt(4) * 2,
                scale: between(0.6, 0.78),
                dx: between(-0.08, 0.08),
                dy: between(-0.08, 0.08),
              ),
    ];
    final right = List.of(left);
    final filled = [
      for (final (i, item) in left.indexed)
        if (item != null) i,
    ]..shuffle(random);
    final changed = filled.take(changes(difficulty)).toSet();
    for (final i in changed) {
      final item = left[i]!;
      SceneItem? swap() => item.copyWith(
        mark: pick([
          for (final m in Mark.values)
            if (m != item.mark) m,
        ]),
      );
      SceneItem? recolour() => item.copyWith(
        tone: pick([
          for (final t in Tone.values)
            if (t != item.tone) t,
        ]),
      );
      SceneItem? turn() => switch (item.mark) {
        Mark.ball || Mark.ring => recolour(),
        Mark.block || Mark.cross => item.copyWith(eighths: item.eighths + 1),
        _ => item.copyWith(
          eighths:
              item.eighths +
              (difficulty == Difficulty.master ? 1 : 2) *
                  (random.nextBool() ? 1 : -1),
        ),
      };
      SceneItem? resize() => item.copyWith(scale: item.scale * 0.62);
      SceneItem? move() => item.copyWith(
        dx: item.dx + (item.dx > 0 ? -0.26 : 0.26),
        dy: item.dy + (item.dy > 0 ? -0.14 : 0.14),
      );
      SceneItem? remove() => null;
      right[i] = pick(switch (difficulty) {
        Difficulty.easy => [remove, swap, recolour],
        Difficulty.medium => [remove, swap, recolour, turn],
        Difficulty.hard => [swap, recolour, turn, turn, resize],
        Difficulty.master => [recolour, turn, turn, resize, move],
      })();
    }
    return ScenePair(columns, rows, left, right, changed);
  }

  static int changes(Difficulty d) => const [3, 3, 4, 5][d.index];
}

enum Spotting { ignored, hit, miss, complete }

class DifferenceGame {
  DifferenceGame(this.difficulty, int seed) : _random = Random(seed) {
    scene = ScenePair.random(_random, difficulty);
  }

  static const rounds = 5;
  static const lives = 3;

  final Difficulty difficulty;
  final Random _random;

  late ScenePair scene;
  final Set<int> found = {};
  int number = 1;
  int misses = 0;
  int spotted = 0;
  int score = 0;

  Duration get limit =>
      Duration(seconds: const [45, 50, 60, 75][difficulty.index]);
  int get total => rounds * ScenePair.changes(difficulty);
  bool get isOver => misses >= lives || number > rounds;
  bool get won => misses < lives && number > rounds;
  double get performance =>
      (spotted / total - 0.08 * misses).clamp(0.0, 1.0).toDouble();

  Spotting tap(int patch, double timeLeft) {
    if (found.contains(patch)) return Spotting.ignored;
    if (!scene.changed.contains(patch)) {
      misses++;
      return Spotting.miss;
    }
    found.add(patch);
    spotted++;
    score += 20 * (difficulty.index + 1);
    if (found.length < scene.changed.length) return Spotting.hit;
    score += (60 * (difficulty.index + 1) * timeLeft.clamp(0.0, 1.0)).round();
    return Spotting.complete;
  }

  void timeUp() => misses++;

  void advance() {
    number++;
    found.clear();
    if (!isOver) scene = ScenePair.random(_random, difficulty);
  }
}
