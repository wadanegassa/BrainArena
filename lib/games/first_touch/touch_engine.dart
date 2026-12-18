import 'dart:math';

import '../game_definition.dart';

class Serve {
  const Serve({
    required this.solid,
    required this.hollow,
    required this.wantsHollow,
    required this.visible,
  });

  final Set<int> solid;
  final Set<int> hollow;

  /// The call: which kind to touch.
  final bool wantsHollow;
  final Duration visible;

  Set<int> get targets => wantsHollow ? hollow : solid;
}

enum Touch { right, fault }

/// Thirty serves. Touch the ball that was called, leave the rest alone.
class TouchGame {
  TouchGame(this.difficulty, int seed) : _random = Random(seed) {
    serve = _make();
  }

  static const serves = 30;
  static const columns = 3;
  static const rows = 4;

  final Difficulty difficulty;
  final Random _random;

  late Serve serve;
  int number = 1;
  int correct = 0;
  int faults = 0;
  int score = 0;
  int streak = 0;
  int bestStreak = 0;
  final List<int> reactions = [];
  double _quality = 0;

  bool get isOver => number > serves;
  bool get won => correct >= serves * 0.7;
  double get performance => (_quality / serves).clamp(0.0, 1.0);

  /// Typical reaction, in milliseconds; null before the first touch.
  int? get reaction {
    if (reactions.isEmpty) return null;
    final sorted = List.of(reactions)..sort();
    return sorted[sorted.length ~/ 2];
  }

  /// Whether the call differs from the serve before, so the view can give
  /// the player a moment to read it.
  bool get callChanges =>
      number > 1 && _hollowAt(number) != _hollowAt(number - 1);

  bool _hollowAt(int n) => switch (difficulty) {
    Difficulty.easy || Difficulty.medium => false,
    Difficulty.hard => (n - 1) ~/ 6 % 2 == 1,
    Difficulty.master => (n - 1) ~/ 4 % 2 == 1,
  };

  Serve _make() {
    final (slow, fast) = const [
      (1500, 1000),
      (1300, 850),
      (1250, 850),
      (1050, 700),
    ][difficulty.index];
    final t = (number - 1) / (serves - 1);
    final spots = List.generate(columns * rows, (i) => i)..shuffle(_random);
    final decoys = switch (difficulty) {
      Difficulty.easy => _random.nextInt(2),
      Difficulty.medium => 1 + _random.nextInt(2),
      Difficulty.hard => 1 + _random.nextInt(3),
      Difficulty.master => 2 + _random.nextInt(3),
    };
    // Now and then there is nothing to touch, and holding still is the point.
    final empty = difficulty != Difficulty.easy && _random.nextInt(7) == 0;
    final target = empty ? <int>{} : {spots.first};
    final rest = spots.skip(1).take(max(decoys, empty ? 1 : 0)).toSet();
    final hollow = _hollowAt(number);
    return Serve(
      solid: hollow ? rest : target,
      hollow: hollow ? target : rest,
      wantsHollow: hollow,
      visible: Duration(milliseconds: (slow + (fast - slow) * t).round()),
    );
  }

  Touch touch(int spot, Duration after) {
    if (!serve.targets.contains(spot)) {
      _fault();
      return Touch.fault;
    }
    reactions.add(after.inMilliseconds);
    final speed = (1.15 - after.inMilliseconds / serve.visible.inMilliseconds)
        .clamp(0.0, 1.0);
    _right(0.55 + 0.45 * speed, (100 * speed).round());
    return Touch.right;
  }

  /// The balls went away untouched.
  Touch expire() {
    if (serve.targets.isEmpty) {
      _right(1, 50);
      return Touch.right;
    }
    _fault();
    return Touch.fault;
  }

  void _right(double quality, int speedPoints) {
    correct++;
    streak++;
    bestStreak = max(bestStreak, streak);
    _quality += quality;
    score += 20 * (difficulty.index + 1) + speedPoints;
  }

  void _fault() {
    faults++;
    streak = 0;
  }

  void advance() {
    number++;
    if (!isOver) serve = _make();
  }
}
