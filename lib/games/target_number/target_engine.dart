import 'dart:math';

import '../game_definition.dart';

enum Op {
  add('+'),
  subtract('−'),
  times('×'),
  divide('÷');

  const Op(this.sign);
  final String sign;

  /// Null when the result would not be a whole number above zero.
  int? apply(int a, int b) => switch (this) {
    Op.add => a + b,
    Op.subtract => a > b ? a - b : null,
    Op.times => a * b,
    Op.divide => b != 0 && a % b == 0 ? a ~/ b : null,
  };
}

class TargetRound {
  const TargetRound(this.numbers, this.target, this.solution);

  final List<int> numbers;
  final int target;

  /// One way there, shown when time runs out.
  final List<String> solution;
}

/// Join numbers two at a time until one of them is the target.
class TargetGame {
  TargetGame(this.difficulty, int seed) : _random = Random(seed) {
    _deal();
  }

  static const rounds = 5;
  static const lives = 3;

  final Difficulty difficulty;
  final Random _random;
  late TargetRound round;

  /// The numbers on the table; null where one was used up.
  late List<int?> tiles;
  final List<List<int?>> _past = [];
  int number = 1;
  int misses = 0;
  int solved = 0;
  int score = 0;

  Duration get limit =>
      Duration(seconds: const [60, 75, 90, 120][difficulty.index]);
  bool get isOver => misses >= lives || number > rounds;
  bool get won => misses < lives && number > rounds;
  double get performance => (solved / rounds).clamp(0.0, 1.0).toDouble();
  bool get canUndo => _past.isNotEmpty;
  bool get reached => tiles.contains(round.target);

  void _deal() {
    final count = const [3, 4, 5, 6][difficulty.index];
    final ops = difficulty == Difficulty.easy
        ? const [Op.add, Op.subtract, Op.times]
        : Op.values;
    final top = const [60, 120, 300, 900][difficulty.index];
    while (true) {
      final numbers = [
        for (var i = 0; i < count; i++)
          difficulty.index >= 2 && i == 0
              ? const [10, 25, 50, 75, 100][_random.nextInt(5)]
              : 2 + _random.nextInt(9),
      ]..shuffle(_random);
      var value = numbers.first;
      final steps = <String>[];
      var fine = true;
      for (final n in numbers.skip(1)) {
        final op = ops[_random.nextInt(ops.length)];
        final (a, b) = value >= n ? (value, n) : (n, value);
        final next = op.apply(a, b);
        if (next == null || next > 999 || next == value) {
          fine = false;
          break;
        }
        steps.add('$a ${op.sign} $b = $next');
        value = next;
      }
      if (!fine || value < 10 || value > top || numbers.contains(value)) {
        continue;
      }
      // Above Easy, two numbers alone must not be enough.
      if (difficulty != Difficulty.easy && _inOneStep(numbers, value)) {
        continue;
      }
      round = TargetRound(List.of(numbers)..shuffle(_random), value, steps);
      tiles = List.of(round.numbers);
      _past.clear();
      return;
    }
  }

  static bool _inOneStep(List<int> numbers, int target) {
    for (var i = 0; i < numbers.length; i++) {
      for (var j = 0; j < numbers.length; j++) {
        if (i == j) continue;
        for (final op in Op.values) {
          if (op.apply(numbers[i], numbers[j]) == target) return true;
        }
      }
    }
    return false;
  }

  bool join(int a, int b, Op op) {
    if (a == b || tiles[a] == null || tiles[b] == null) return false;
    final value = op.apply(tiles[a]!, tiles[b]!);
    if (value == null || value > 99999) return false;
    _past.add(List.of(tiles));
    tiles[a] = null;
    tiles[b] = value;
    return true;
  }

  void undo() {
    if (canUndo) tiles = _past.removeLast();
  }

  void solve(double timeLeft) {
    solved++;
    score +=
        80 * (difficulty.index + 1) + (80 * timeLeft.clamp(0.0, 1.0)).round();
  }

  void timeUp() => misses++;

  void advance() {
    number++;
    if (!isOver) _deal();
  }
}
