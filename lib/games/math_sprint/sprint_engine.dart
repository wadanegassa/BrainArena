import 'dart:math';

import '../game_definition.dart';

class Sum {
  const Sum(this.before, this.after, this.answer);

  /// Text either side of the gap the player fills.
  final String before;
  final String after;
  final int answer;

  String get spoken => '$before blank $after'
      .replaceAll('×', 'times')
      .replaceAll('÷', 'divided by')
      .replaceAll('−', 'minus');
}

/// Sixty seconds. Every fifth right answer steps the sums up, and an unbroken
/// run multiplies the points.
class SprintGame {
  SprintGame(this.difficulty, int seed) : _random = Random(seed) {
    sum = _make();
  }

  static const length = Duration(seconds: 60);

  final Difficulty difficulty;
  final Random _random;

  late Sum sum;
  String typed = '';
  int correct = 0;
  int wrong = 0;
  int combo = 0;
  int bestCombo = 0;
  int score = 0;

  /// Right answers needed for a win.
  int get target => const [12, 14, 14, 14][difficulty.index];

  int get stage => correct ~/ 5;
  int get multiplier => min(1 + combo ~/ 5, 4);
  bool get won => correct >= target;
  double get performance => (correct / (target * 2)).clamp(0.0, 1.0).toDouble();

  SprintResult press(int digit) {
    typed += '$digit';
    if (typed.length < '${sum.answer}'.length) return SprintResult.typing;
    if (int.parse(typed) == sum.answer) {
      correct++;
      score += 10 * (difficulty.index + 1) * multiplier;
      combo++;
      bestCombo = max(bestCombo, combo);
      _advance();
      return SprintResult.right;
    }
    typed = '';
    combo = 0;
    wrong++;
    return SprintResult.wrong;
  }

  void backspace() {
    if (typed.isNotEmpty) typed = typed.substring(0, typed.length - 1);
  }

  void skip() {
    combo = 0;
    _advance();
  }

  void _advance() {
    typed = '';
    final old = sum;
    do {
      sum = _make();
    } while (sum.before == old.before && sum.after == old.after);
  }

  int _between(int low, int high) => low + _random.nextInt(high - low + 1);

  Sum _make() {
    final int level = difficulty.index * 2 + min(stage, 4);
    final kinds = [
      _add,
      _subtract,
      if (level >= 2) _multiply,
      if (level >= 4) _divide,
      if (level >= 7) _chain,
    ];
    return kinds[_random.nextInt(kinds.length)](level);
  }

  /// From Medium up, the gap may sit inside the sum.
  Sum _pose(int a, String op, int b, int result) {
    if (difficulty != Difficulty.easy && _random.nextInt(3) == 0) {
      return _random.nextBool()
          ? Sum('', '$op $b = $result', a)
          : Sum('$a $op', '= $result', b);
    }
    return Sum('$a $op $b =', '', result);
  }

  Sum _add(int level) {
    final top = 9 + level * 9;
    final (a, b) = (_between(2, top), _between(2, top));
    return _pose(a, '+', b, a + b);
  }

  Sum _subtract(int level) {
    final top = 9 + level * 9;
    final (b, rest) = (_between(2, top), _between(1, top));
    return _pose(b + rest, '−', b, rest);
  }

  Sum _multiply(int level) {
    final a = _between(2, min(4 + level, 12));
    final b = _between(2, level >= 7 ? 15 : 9);
    return _pose(a, '×', b, a * b);
  }

  Sum _divide(int level) {
    final b = _between(2, min(3 + level, 12));
    final q = _between(2, level >= 7 ? 15 : 9);
    return _pose(b * q, '÷', b, q);
  }

  Sum _chain(int level) {
    final (a, b) = (_between(2, 9), _between(2, 9));
    final c = _between(2, 20);
    return c < a * b && _random.nextBool()
        ? Sum('$a × $b − $c =', '', a * b - c)
        : Sum('$a × $b + $c =', '', a * b + c);
  }
}

enum SprintResult { typing, right, wrong }
