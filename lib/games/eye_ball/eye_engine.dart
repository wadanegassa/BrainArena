import 'dart:math';

import '../game_definition.dart';

class EyeBall {
  EyeBall(this.x, this.y, this.dx, this.dy);
  double x, y, dx, dy;
}

/// Identical balls on the move, a few of them yours. Distances are in widths
/// of the court.
class EyeGame {
  EyeGame(this.difficulty, int seed) : _random = Random(seed) {
    _deal();
  }

  static const rounds = 6;
  static const lives = 3;
  static const height = 1.1;
  static const radius = 0.052;
  static const step = Duration(microseconds: 8000);

  final Difficulty difficulty;
  final Random _random;
  late List<EyeBall> balls;

  /// The first [targets] balls are the ones to follow.
  int get targets =>
      const [2, 3, 3, 4][difficulty.index] + (number > rounds ~/ 2 ? 1 : 0);
  int get total => const [6, 8, 9, 11][difficulty.index];
  double get speed => const [0.26, 0.32, 0.42, 0.48][difficulty.index];
  Duration get travel =>
      Duration(seconds: const [5, 6, 6, 7][difficulty.index]);

  final Set<int> picked = {};
  int number = 1;
  int correct = 0;
  int misses = 0;
  int score = 0;

  bool isTarget(int i) => i < targets;
  bool get roundDone =>
      misses >= lives || picked.where(isTarget).length == targets;
  bool get isOver => misses >= lives || number > rounds;
  bool get won => misses < lives && number > rounds;
  double get performance =>
      won ? (1 - 0.15 * misses).clamp(0.0, 1.0) : 0.5 * (number - 1) / rounds;

  void _deal() {
    picked.clear();
    balls = [];
    while (balls.length < total) {
      final x = radius * 1.4 + _random.nextDouble() * (1 - radius * 2.8);
      final y = radius * 1.4 + _random.nextDouble() * (height - radius * 2.8);
      final clear = balls.every((b) => _far(b.x - x, b.y - y, radius * 2.8));
      if (!clear) continue;
      final way = _random.nextDouble() * 2 * pi;
      balls.add(EyeBall(x, y, cos(way) * speed, sin(way) * speed));
    }
  }

  static bool _far(double dx, double dy, double d) => dx * dx + dy * dy > d * d;

  /// Moves everything on by one [step].
  void tick() {
    final dt = step.inMicroseconds / 1e6;
    for (final b in balls) {
      b.x += b.dx * dt;
      b.y += b.dy * dt;
      if (b.x < radius) b.dx = b.dx.abs();
      if (b.x > 1 - radius) b.dx = -b.dx.abs();
      if (b.y < radius) b.dy = b.dy.abs();
      if (b.y > height - radius) b.dy = -b.dy.abs();
      b.x = b.x.clamp(radius, 1 - radius);
      b.y = b.y.clamp(radius, height - radius);
    }
    for (var i = 0; i < balls.length; i++) {
      for (var j = i + 1; j < balls.length; j++) {
        _bounce(balls[i], balls[j]);
      }
    }
  }

  /// Equal balls trade the part of their speed that lies along the line
  /// between them. Both then go on at full pace, so none can be told apart.
  void _bounce(EyeBall a, EyeBall b) {
    final (nx, ny) = (b.x - a.x, b.y - a.y);
    final gap = sqrt(nx * nx + ny * ny);
    if (gap >= radius * 2 || gap == 0) return;
    final (ux, uy) = (nx / gap, ny / gap);
    final closing = (a.dx - b.dx) * ux + (a.dy - b.dy) * uy;
    if (closing <= 0) return;
    a
      ..dx -= closing * ux
      ..dy -= closing * uy;
    b
      ..dx += closing * ux
      ..dy += closing * uy;
    for (final ball in [a, b]) {
      final v = sqrt(ball.dx * ball.dx + ball.dy * ball.dy);
      if (v < 1e-6) {
        ball
          ..dx = speed
          ..dy = 0;
      } else {
        ball
          ..dx *= speed / v
          ..dy *= speed / v;
      }
    }
  }

  /// The ball nearest to a touch, if any is close.
  int? at(double x, double y) {
    int? best;
    var reach = radius * 2;
    for (final (i, b) in balls.indexed) {
      final d = sqrt(pow(b.x - x, 2) + pow(b.y - y, 2));
      if (d < reach) {
        reach = d;
        best = i;
      }
    }
    return best;
  }

  bool pick(int i) {
    picked.add(i);
    if (!isTarget(i)) {
      misses++;
      return false;
    }
    correct++;
    score += 25 * (difficulty.index + 1);
    return true;
  }

  void advance() {
    number++;
    if (!isOver) _deal();
  }
}
