import 'dart:math';

import '../game_definition.dart';

/// Ten numbers to hold in mind. One digit more after a success, one fewer
/// after a miss.
class DigitsGame {
  DigitsGame(this.difficulty, int seed) : _random = Random(seed) {
    _deal();
  }

  static const rounds = 10;
  static const lives = 3;

  final Difficulty difficulty;
  final Random _random;
  late String shown;
  String typed = '';
  int number = 1;
  int misses = 0;
  int recalled = 0;
  int longest = 0;
  int score = 0;

  late int _length = const [3, 4, 4, 5][difficulty.index];

  bool get backwards => difficulty.index >= Difficulty.hard.index;
  String get answer => backwards ? shown.split('').reversed.join() : shown;
  Duration get showFor => Duration(
    milliseconds:
        500 + const [750, 600, 650, 480][difficulty.index] * shown.length,
  );
  bool get isOver => misses >= lives || number > rounds;
  bool get won => misses < lives && number > rounds;
  double get performance => recalled / rounds;

  void _deal() {
    final out = StringBuffer();
    var last = -1;
    while (out.length < _length) {
      final d = _random.nextInt(10);
      if (d == last || out.isEmpty && d == 0) continue;
      out.write(d);
      last = d;
    }
    shown = '$out';
  }

  /// Null while there is more to type, otherwise whether it was right.
  bool? press(int digit) {
    if (typed.length < shown.length) typed += '$digit';
    if (typed.length < shown.length) return null;
    final right = typed == answer;
    if (right) {
      recalled++;
      longest = max(longest, shown.length);
      score += 15 * shown.length * (backwards ? 3 : 2);
    } else {
      misses++;
    }
    return right;
  }

  void backspace() {
    if (typed.isNotEmpty) typed = typed.substring(0, typed.length - 1);
  }

  void advance({required bool success}) {
    _length = success ? min(_length + 1, 12) : max(3, _length - 1);
    number++;
    typed = '';
    if (!isOver) _deal();
  }
}
