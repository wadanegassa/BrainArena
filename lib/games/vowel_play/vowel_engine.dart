import 'dart:math';

import '../game_definition.dart';
import '../words/word_lists.dart';

const vowels = ['A', 'E', 'I', 'O', 'U'];

/// Words with the vowels knocked out.
class VowelGame {
  VowelGame(this.difficulty, int seed) {
    final random = Random(seed);
    final (low, high) = const [
      (4, 5),
      (5, 7),
      (6, 9),
      (7, 9),
    ][difficulty.index];
    final pool = {
      for (final t in wordThemes)
        for (final w in t.words)
          if (w.length >= low &&
              w.length <= high &&
              w.split('').where(vowels.contains).length >=
                  (difficulty == Difficulty.easy ? 1 : 2))
            w: t.name,
    };
    final picked = (pool.keys.toList()..shuffle(random)).take(rounds);
    _words = [for (final w in picked) (w, pool[w]!)];
  }

  static const rounds = 10;
  static const lives = 3;

  final Difficulty difficulty;
  late final List<(String word, String theme)> _words;
  final List<String> typed = [];
  int number = 1;
  int correct = 0;
  int misses = 0;
  int score = 0;

  Duration get limit =>
      Duration(seconds: const [20, 16, 14, 16][difficulty.index]);
  String get word => _words[min(number, rounds) - 1].$1;
  String get theme => _words[min(number, rounds) - 1].$2;
  bool get showsTheme => difficulty != Difficulty.master;

  /// Where the vowels belong.
  List<int> get gaps => [
    for (var i = 0; i < word.length; i++)
      if (vowels.contains(word[i])) i,
  ];
  bool get isFull => typed.length == gaps.length;
  bool get isRight => isFull && typed.join() == gaps.map((i) => word[i]).join();
  bool get isOver => misses >= lives || number > rounds;
  bool get won => misses < lives && number > rounds;
  double get performance => correct / rounds;

  /// Judges the word once its last gap is filled, or when time runs out.
  bool judge(double timeLeft) {
    if (!isRight) {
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
    typed.clear();
  }
}
