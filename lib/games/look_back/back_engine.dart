import 'dart:math';

import '../game_definition.dart';

/// Is the ball where it was [back] turns ago?
class BackGame {
  BackGame(this.difficulty, int seed) {
    final random = Random(seed);
    for (var i = 0; i < questions + back; i++) {
      final old = i >= back ? places[i - back] : null;
      if (old != null && random.nextInt(5) < 2) {
        places.add(old);
        continue;
      }
      // From Hard up some balls repeat a different turn, to catch guesses.
      final lure = i > back ? places[i - back + (back > 1 ? 1 : -1)] : null;
      if (difficulty.index >= Difficulty.hard.index &&
          lure != null &&
          lure != old &&
          random.nextInt(3) == 0) {
        places.add(lure);
        continue;
      }
      int place;
      do {
        place = random.nextInt(9);
      } while (place == old);
      places.add(place);
    }
  }

  static const lives = 3;

  final Difficulty difficulty;

  /// Squares of a three by three board.
  final List<int> places = [];
  int turn = 0;
  int correct = 0;
  int misses = 0;
  int score = 0;

  int get back => const [1, 2, 2, 3][difficulty.index];
  int get questions => const [12, 14, 18, 18][difficulty.index];
  Duration get limit =>
      Duration(milliseconds: const [3000, 3000, 2200, 2600][difficulty.index]);

  /// The first few balls have nothing to be compared with.
  bool get asking => turn >= back;
  int get number => turn - back + 1;
  int get place => places[turn];
  bool get isSame => place == places[turn - back];
  bool get won => misses < lives && turn >= places.length;
  bool get isOver => misses >= lives || turn >= places.length;
  double get performance =>
      won ? (1 - 0.15 * misses).clamp(0.0, 1.0) : 0.5 * correct / questions;

  /// Null when time ran out.
  bool answer(bool? same, double timeLeft) {
    if (same != isSame) {
      misses++;
      return false;
    }
    correct++;
    score +=
        20 * (difficulty.index + 1) + (20 * timeLeft.clamp(0.0, 1.0)).round();
    return true;
  }

  void advance() => turn++;
}
