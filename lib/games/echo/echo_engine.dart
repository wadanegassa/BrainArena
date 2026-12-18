import 'dart:math';

import '../game_definition.dart';

enum Repeat { hit, complete, miss }

/// A growing tune of pads to repeat; on Master, back to front.
class EchoGame {
  EchoGame(this.difficulty, int seed) : _random = Random(seed) {
    for (var i = 0; i < 3; i++) {
      _grow();
    }
  }

  static const lives = 3;

  final Difficulty difficulty;
  final Random _random;
  final List<int> tune = [];
  int at = 0;
  int misses = 0;
  int longest = 0;
  int score = 0;

  int get pads => const [4, 6, 9, 9][difficulty.index];
  int get target => const [8, 9, 10, 9][difficulty.index];
  bool get backwards => difficulty == Difficulty.master;
  bool get won => longest >= target;
  bool get isOver => won || misses >= lives;
  double get performance =>
      won ? (1 - 0.2 * misses).clamp(0.0, 1.0) : 0.5 * longest / target;

  int get expected => backwards ? tune[tune.length - 1 - at] : tune[at];

  void _grow() {
    int next;
    do {
      next = _random.nextInt(pads);
      // Three of the same in a row are hard to count and no fun.
    } while (tune.length > 1 &&
        tune.last == next &&
        tune[tune.length - 2] == next);
    tune.add(next);
  }

  Repeat press(int pad) {
    if (pad != expected) {
      misses++;
      at = 0;
      return Repeat.miss;
    }
    at++;
    if (at < tune.length) return Repeat.hit;
    longest = tune.length;
    score += 15 * tune.length * (difficulty.index + 1);
    at = 0;
    return Repeat.complete;
  }

  void advance() => _grow();
}
