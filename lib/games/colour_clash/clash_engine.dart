import 'dart:math';

import '../game_definition.dart';

enum Hue { red, blue, green, yellow }

class ClashCard {
  const ClashCard(this.word, this.ink, {required this.askInk});

  final Hue word;
  final Hue ink;

  /// Whether to answer with the ink, or with what the word says.
  final bool askInk;
  Hue get answer => askInk ? ink : word;
}

/// Forty-five seconds of reading one thing and answering another.
class ClashGame {
  ClashGame(this.difficulty, int seed) : _random = Random(seed) {
    card = _deal(null);
  }

  static const length = Duration(seconds: 45);

  final Difficulty difficulty;
  final Random _random;
  late ClashCard card;
  int correct = 0;
  int wrong = 0;
  int combo = 0;
  int bestCombo = 0;
  int score = 0;

  int get target => const [18, 20, 20, 22][difficulty.index];
  int get multiplier => min(1 + combo ~/ 6, 4);
  bool get won => correct - wrong >= target;
  double get performance =>
      ((correct - wrong) / (target * 1.8)).clamp(0.0, 1.0);

  ClashCard _deal(ClashCard? last) {
    while (true) {
      final word = Hue.values[_random.nextInt(4)];
      final clash = difficulty != Difficulty.easy || _random.nextInt(3) > 0;
      final ink = clash
          ? Hue.values[(word.index + 1 + _random.nextInt(3)) % 4]
          : word;
      final ask = switch (difficulty) {
        Difficulty.easy || Difficulty.medium => true,
        // Hard changes its mind every five cards, Master on any card.
        Difficulty.hard => (correct + wrong) ~/ 5 % 2 == 0,
        Difficulty.master => _random.nextBool(),
      };
      if (last == null || last.word != word || last.ink != ink) {
        return ClashCard(word, ink, askInk: ask);
      }
    }
  }

  bool answer(Hue hue) {
    final right = hue == card.answer;
    if (right) {
      correct++;
      score += 5 * (difficulty.index + 1) * multiplier;
      combo++;
      bestCombo = max(bestCombo, combo);
    } else {
      wrong++;
      combo = 0;
    }
    card = _deal(card);
    return right;
  }
}
