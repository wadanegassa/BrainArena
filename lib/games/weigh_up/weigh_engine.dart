import 'dart:math';

import '../game_definition.dart';

class Weight {
  const Weight(this.text, this.value);
  final String text;
  final int value;
}

/// Two sums, one heavier. Close enough that a glance is not quite enough.
class WeighGame {
  WeighGame(this.difficulty, int seed) : _random = Random(seed) {
    _deal();
  }

  static const rounds = 15;
  static const lives = 3;

  final Difficulty difficulty;
  final Random _random;
  late Weight left;
  late Weight right;
  int number = 1;
  int correct = 0;
  int misses = 0;
  int score = 0;

  Duration get limit =>
      Duration(seconds: const [10, 9, 9, 10][difficulty.index]);
  bool get leftIsHeavier => left.value > right.value;
  bool get isOver => misses >= lives || number > rounds;
  bool get won => misses < lives && number > rounds;
  double get performance => correct / rounds;

  int _in(int low, int high) => low + _random.nextInt(high - low + 1);

  Weight _sum(int low, int high) {
    final (a, b) = (_in(low, high), _in(low, high));
    return Weight('$a + $b', a + b);
  }

  Weight _less(int low, int high) {
    final (a, b) = (_in(low, high), _in(low ~/ 2, low));
    return Weight('${a + b} − $b', a);
  }

  Weight _times(int low, int high, int top) {
    final (a, b) = (_in(low, high), _in(3, top));
    return Weight('$a × $b', a * b);
  }

  Weight _share() {
    final (per, whole) = const [
      (10, 10), (20, 5), (25, 4), (30, 10), (40, 5), (60, 5), (75, 4), //
    ][_random.nextInt(7)];
    final n = whole * _in(60 ~/ whole, 240 ~/ whole);
    return Weight('$per% of $n', per * n ~/ 100);
  }

  Weight _any() => switch (difficulty) {
    Difficulty.easy => _random.nextBool() ? _sum(6, 30) : _less(12, 45),
    Difficulty.medium => switch (_random.nextInt(3)) {
      0 => _sum(15, 60),
      1 => _less(25, 90),
      _ => _times(4, 12, 9),
    },
    Difficulty.hard => switch (_random.nextInt(3)) {
      0 => _sum(45, 160),
      _ => _times(11, 29, 9),
    },
    Difficulty.master => switch (_random.nextInt(3)) {
      0 => _share(),
      1 => _times(12, 24, 14),
      _ => _sum(25, 140),
    },
  };

  void _deal() {
    final gap = const [0.3, 0.22, 0.14, 0.12][difficulty.index];
    while (true) {
      left = _any();
      right = _any();
      final (a, b) = (left.value, right.value);
      // Two of the same kind of easy sum is dull, but never unfair.
      if (a != b && (a - b).abs() <= max(a, b) * gap) return;
    }
  }

  /// Null when time ran out.
  bool answer({required bool? left, required double timeLeft}) {
    if (left != leftIsHeavier) {
      misses++;
      return false;
    }
    correct++;
    score +=
        25 * (difficulty.index + 1) + (30 * timeLeft.clamp(0.0, 1.0)).round();
    return true;
  }

  void advance() {
    number++;
    if (!isOver) _deal();
  }
}
