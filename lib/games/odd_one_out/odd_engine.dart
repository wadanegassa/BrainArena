import 'dart:math';

import '../game_definition.dart';
import '../words/word_lists.dart';

/// Themes far enough apart that no word could pass for the other set's.
const _distinct = [
  'In the kitchen', 'Music', 'Animals', 'Fruit', 'Space', 'Jobs', //
  'The body', 'Clothes', 'Weather', 'Sports', 'Feelings',
];

/// Words that would also fit another of those themes, and so never appear.
const ambiguousWords = {
  'APRON', 'ASTRONAUT', 'BAKER', 'CALM', 'CHEF', 'CRICKET', 'HEART', //
  'PILOT', 'SINGER', 'SQUASH', 'SUNSHINE', 'TAILOR', 'TRAINERS',
};

List<String> _usable(WordTheme theme) => [
  for (final w in theme.words)
    if (!ambiguousWords.contains(w)) w,
];

class OddRound {
  const OddRound(this.words, this.odd, this.theme);
  final List<String> words;
  final String odd;

  /// What the others have in common.
  final String theme;
}

class OddGame {
  OddGame(this.difficulty, int seed) : _random = Random(seed) {
    _deal();
  }

  static const rounds = 12;
  static const lives = 3;

  final Difficulty difficulty;
  final Random _random;
  final Set<String> _used = {};
  late OddRound round;
  int number = 1;
  int correct = 0;
  int misses = 0;
  int score = 0;

  Duration get limit =>
      Duration(seconds: const [15, 12, 9, 7][difficulty.index]);
  bool get isOver => misses >= lives || number > rounds;
  bool get won => misses < lives && number > rounds;
  double get performance => correct / rounds;

  void _deal() {
    final count = const [4, 5, 6, 8][difficulty.index];
    final themes = [
      for (final t in wordThemes)
        if (_distinct.contains(t.name)) t,
    ]..shuffle(_random);
    final [home, away, ...] = themes;
    final words = (_usable(home)..shuffle(_random)).take(count - 1);
    final odd = (_usable(away)..shuffle(_random)).firstWhere(
      _used.add,
      orElse: () => _usable(away).first,
    );
    round = OddRound([...words, odd]..shuffle(_random), odd, home.name);
  }

  bool answer(String? word, double timeLeft) {
    if (word != round.odd) {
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
