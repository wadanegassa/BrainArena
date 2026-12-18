import 'dart:math';

import '../game_definition.dart';

/// Touch the numbers in order, against the clock.
class HuntGame {
  HuntGame(this.difficulty, int seed) : _random = Random(seed) {
    numbers = List.generate(side * side, (i) => i + 1)..shuffle(_random);
  }

  final Difficulty difficulty;
  final Random _random;
  late final List<int> numbers;
  int next = 1;
  int wrong = 0;

  int get side => const [4, 5, 6, 5][difficulty.index];

  /// On Master everything still to find moves after each touch.
  bool get shuffles => difficulty == Difficulty.master;
  Duration get limit =>
      Duration(seconds: const [40, 70, 120, 100][difficulty.index]);
  bool get done => next > numbers.length;
  bool isFound(int cell) => numbers[cell] < next;

  bool? touch(int cell) {
    if (isFound(cell)) return null;
    if (numbers[cell] != next) {
      wrong++;
      return false;
    }
    next++;
    if (shuffles && !done) {
      final open = [
        for (var i = 0; i < numbers.length; i++)
          if (!isFound(i)) i,
      ];
      final values = [for (final i in open) numbers[i]]..shuffle(_random);
      for (final (k, i) in open.indexed) {
        numbers[i] = values[k];
      }
    }
    return true;
  }

  double performance(Duration time) {
    if (!done) return 0.4 * (next - 1) / numbers.length;
    final used = time.inMilliseconds / limit.inMilliseconds;
    // Full marks at half the time allowed.
    return (1.3 - 0.6 * used - 0.04 * wrong).clamp(0.4, 1.0);
  }

  int score(Duration time) =>
      (const [300, 600, 1000, 1200][difficulty.index] * performance(time))
          .round();
}
