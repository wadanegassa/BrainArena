import 'dart:math';

import '../game_definition.dart';

typedef Square = (int x, int y);

/// A shape of joined squares that is not its own mirror image.
List<Square> chiralShape(int size, Random random) {
  while (true) {
    final cells = <Square>{(0, 0)};
    while (cells.length < size) {
      final (x, y) = cells.elementAt(random.nextInt(cells.length));
      final (dx, dy) = const [
        (1, 0),
        (0, 1),
        (-1, 0),
        (0, -1),
      ][random.nextInt(4)];
      cells.add((x + dx, y + dy));
    }
    final shape = _settled(cells);
    final wide = shape.map((c) => c.$1).reduce(max) + 1;
    final high = shape.map((c) => c.$2).reduce(max) + 1;
    if (max(wide, high) > 4 || min(wide, high) < 2) continue;
    if (!isOwnMirror(shape)) return shape;
  }
}

/// Moved to the corner and sorted, so equal shapes compare equal.
List<Square> _settled(Iterable<Square> cells) {
  final left = cells.map((c) => c.$1).reduce(min);
  final top = cells.map((c) => c.$2).reduce(min);
  return [for (final (x, y) in cells) (x - left, y - top)]
    ..sort((a, b) => a.$1 != b.$1 ? a.$1 - b.$1 : a.$2 - b.$2);
}

/// Whether some turn of the mirror image is the shape itself.
bool isOwnMirror(List<Square> shape) {
  final want = _settled(shape).join();
  var turned = _settled([for (final (x, y) in shape) (-x, y)]);
  for (var i = 0; i < 4; i++) {
    if (turned.join() == want) return true;
    turned = _settled([for (final (x, y) in turned) (-y, x)]);
  }
  return false;
}

class TurnedRound {
  const TurnedRound(this.shape, this.degrees, {required this.flipped});
  final List<Square> shape;

  /// Clockwise, from -180 to 180 and never 0.
  final int degrees;
  final bool flipped;
}

class TurnedGame {
  TurnedGame(this.difficulty, int seed) : _random = Random(seed) {
    _deal();
  }

  static const rounds = 12;
  static const lives = 3;

  final Difficulty difficulty;
  final Random _random;
  late TurnedRound round;
  int number = 1;
  int correct = 0;
  int misses = 0;
  int score = 0;

  Duration get limit =>
      Duration(seconds: const [12, 10, 10, 8][difficulty.index]);
  bool get isOver => misses >= lives || number > rounds;
  bool get won => misses < lives && number > rounds;
  double get performance => correct / rounds;

  void _deal() {
    final step = const [90, 90, 45, 30][difficulty.index];
    final turns = 360 ~/ step;
    var degrees = step * (1 + _random.nextInt(turns - 1));
    if (degrees > 180) degrees -= 360;
    round = TurnedRound(
      chiralShape(const [4, 5, 6, 7][difficulty.index], _random),
      degrees,
      flipped: _random.nextBool(),
    );
  }

  /// Null when time ran out.
  bool answer({required bool? flipped, required double timeLeft}) {
    if (flipped != round.flipped) {
      misses++;
      return false;
    }
    correct++;
    score +=
        30 * (difficulty.index + 1) + (40 * timeLeft.clamp(0.0, 1.0)).round();
    return true;
  }

  void advance() {
    number++;
    if (!isOver) _deal();
  }
}
