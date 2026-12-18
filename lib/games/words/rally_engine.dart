import 'dart:math';

import '../game_definition.dart';
import 'word_lists.dart';

class RallyWord {
  const RallyWord(this.word, this.theme, this.letters);

  final String word;
  final String theme;

  /// The word's letters, shuffled.
  final List<String> letters;
}

enum Spell { typing, right, wrong }

/// Ten jumbled words with their theme as the only clue.
class RallyGame {
  RallyGame(this.difficulty, int seed) {
    final random = Random(seed);
    final (low, high) = const [
      (4, 5),
      (5, 6),
      (6, 7),
      (8, 9),
    ][difficulty.index];
    final pool = <String, String>{};
    for (final theme in wordThemes) {
      for (final w in theme.words) {
        if (w.length >= low && w.length <= high) pool[w] = theme.name;
      }
    }
    final picked = pool.keys.toList()..shuffle(random);
    words = [
      for (final w in picked.take(rounds))
        RallyWord(w, pool[w]!, _jumble(w, random)),
    ];
  }

  static const rounds = 10;
  static const lives = 3;

  final Difficulty difficulty;
  late final List<RallyWord> words;

  /// Letters chosen so far, as positions in the jumble.
  final List<int> picked = [];
  int number = 1;
  int solved = 0;
  int misses = 0;
  int hints = 0;
  int score = 0;
  bool _hinted = false;

  RallyWord get current => words[min(number, rounds) - 1];
  Duration get limit =>
      Duration(seconds: const [30, 35, 40, 50][difficulty.index]);
  bool get isOver => misses >= lives || number > rounds;
  bool get won => misses < lives && number > rounds;
  double get performance =>
      (solved / rounds - 0.04 * hints).clamp(0.0, 1.0).toDouble();

  String get typed => [for (final i in picked) current.letters[i]].join();

  static List<String> _jumble(String word, Random random) {
    final letters = word.split('');
    do {
      letters.shuffle(random);
    } while (letters.join() == word);
    return letters;
  }

  Spell pick(int i, double timeLeft) {
    if (picked.contains(i)) return Spell.typing;
    picked.add(i);
    if (picked.length < current.word.length) return Spell.typing;
    if (typed != current.word) return Spell.wrong;
    solved++;
    final points =
        40 * (difficulty.index + 1) + (60 * timeLeft.clamp(0.0, 1.0)).round();
    score += _hinted ? points ~/ 2 : points;
    return Spell.right;
  }

  void drop() {
    if (picked.isNotEmpty) picked.removeLast();
  }

  void clear() => picked.clear();

  /// Keeps the letters that are right so far and adds the next one.
  void hint() {
    final word = current.word;
    var good = 0;
    while (good < picked.length && typed[good] == word[good]) {
      good++;
    }
    picked.removeRange(good, picked.length);
    // Leave the last letter to the player.
    if (good >= word.length - 1) return;
    for (var i = 0; i < word.length; i++) {
      if (!picked.contains(i) && current.letters[i] == word[good]) {
        picked.add(i);
        break;
      }
    }
    hints++;
    _hinted = true;
  }

  void giveUp() => misses++;

  void advance() {
    number++;
    picked.clear();
    _hinted = false;
  }
}
