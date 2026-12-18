import 'dart:math';

import '../game_definition.dart';

class SequenceRound {
  const SequenceRound(this.shown, this.answer, this.options, this.rule);

  final List<int> shown;
  final int answer;
  final List<int> options;

  /// Said after the answer, so a miss still teaches something.
  final String rule;
}

typedef _Series = (List<int> terms, String rule);

/// Ten rows of numbers; say what comes next.
class SequenceGame {
  SequenceGame(this.difficulty, int seed) : _random = Random(seed) {
    round = _make();
  }

  static const rounds = 10;
  static const lives = 3;

  final Difficulty difficulty;
  final Random _random;

  late SequenceRound round;
  int number = 1;
  int correct = 0;
  int misses = 0;
  int score = 0;

  Duration get limit =>
      Duration(seconds: const [30, 35, 40, 40][difficulty.index]);
  bool get isOver => misses >= lives || number > rounds;
  bool get won => misses < lives && number > rounds;
  double get performance => correct / rounds;

  /// [choice] is null when time ran out. Returns the points earned.
  int answer(int? choice, double timeLeft) {
    if (choice != round.answer) {
      misses++;
      return 0;
    }
    correct++;
    final points =
        50 * (difficulty.index + 1) + (50 * timeLeft.clamp(0.0, 1.0)).round();
    score += points;
    return points;
  }

  void advance() {
    number++;
    if (!isOver) round = _make();
  }

  int _in(int low, int high) => low + _random.nextInt(high - low + 1);

  SequenceRound _make() {
    final hard = number > rounds ~/ 2;
    final kinds = switch (difficulty) {
      Difficulty.easy => [_add, _takeAway, if (hard) _double],
      Difficulty.medium => [_add, _double, _growing, if (hard) _alternating],
      Difficulty.hard => [
        _growing,
        _alternating,
        _sumOfTwo,
        _squares,
        if (hard) _timesPlus,
      ],
      Difficulty.master => [
        _timesPlus,
        _alternating,
        _squares,
        _sumOfTwo,
        _interleaved,
        _growingFast,
      ],
    };
    final (terms, rule) = kinds[_random.nextInt(kinds.length)]();
    final answer = terms.removeLast();
    return SequenceRound(terms, answer, _options(terms, answer), rule);
  }

  /// Three near misses: the slips people actually make.
  List<int> _options(List<int> shown, int answer) {
    final step = shown.last - shown[shown.length - 2];
    final pool = [
      shown.last + step,
      answer + 1,
      answer - 1,
      answer + step,
      answer + 2,
      answer + 10,
      answer - 10,
      answer - 2,
      answer + 3,
      answer + 4,
    ].where((n) => n != answer && n > 0 && n != shown.last).toSet().toList();
    final first = pool.take(2).toList();
    final rest = pool.skip(2).toList()..shuffle(_random);
    return [answer, ...first, ...rest].take(4).toList()..shuffle(_random);
  }

  _Series _add() {
    final (a, d) = (_in(1, 20), _in(2, 6 + 3 * difficulty.index + number));
    return ([for (var i = 0; i < 6; i++) a + d * i], 'Add $d each time');
  }

  _Series _takeAway() {
    final d = _in(2, 6 + number);
    final a = _in(1, 15) + d * 5;
    return ([for (var i = 0; i < 6; i++) a - d * i], 'Take away $d each time');
  }

  _Series _double() {
    final k = difficulty == Difficulty.easy ? 2 : _in(2, 3);
    final a = _in(1, k == 2 ? 7 : 4);
    return (
      [for (var i = 0; i < 6; i++) a * pow(k, i).toInt()],
      k == 2 ? 'Double each time' : 'Times three each time',
    );
  }

  _Series _growing() {
    final (a, d, g) = (_in(1, 12), _in(1, 5), _in(1, 4));
    final out = [a];
    for (var i = 0; i < 5; i++) {
      out.add(out.last + d + g * i);
    }
    return (out, 'The gap grows by $g each time');
  }

  _Series _growingFast() {
    final (a, d) = (_in(1, 9), _in(1, 3));
    final out = [a];
    for (var i = 0; i < 5; i++) {
      out.add(out.last + d * pow(2, i).toInt());
    }
    return (out, 'The gap doubles each time');
  }

  _Series _alternating() {
    final up = _in(5, 14);
    final down = _in(2, up - 2);
    final out = [_in(2, 20)];
    for (var i = 0; i < 6; i++) {
      out.add(out.last + (i.isEven ? up : -down));
    }
    return (out, 'Add $up, then take away $down');
  }

  _Series _sumOfTwo() {
    final out = [_in(1, 6), _in(2, 9)];
    for (var i = 0; i < 5; i++) {
      out.add(out[i] + out[i + 1]);
    }
    return (out, 'Each number is the last two added together');
  }

  _Series _squares() {
    final (from, off) = (_in(1, 6), _in(-3, 6));
    return (
      [for (var i = 0; i < 6; i++) (from + i) * (from + i) + off + 3],
      off == -3
          ? 'Square numbers: ${from + 5} × ${from + 5}'
          : 'Square numbers plus ${off + 3}',
    );
  }

  _Series _timesPlus() {
    final (k, c) = (_in(2, 3), _in(1, 5));
    final out = [_in(1, 4)];
    for (var i = 0; i < 4; i++) {
      out.add(out.last * k + c);
    }
    return (out, 'Times $k, then add $c');
  }

  _Series _interleaved() {
    final (a, b) = (_in(1, 20), _in(30, 60));
    final (p, q) = (_in(2, 9), _in(2, 5));
    return (
      [
        for (var i = 0; i < 4; i++) ...[a + p * i, b - q * i],
      ]..removeLast(),
      'Two rows in one: one adds $p, the other takes away $q',
    );
  }
}
