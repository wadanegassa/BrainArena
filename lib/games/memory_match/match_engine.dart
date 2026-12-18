import 'dart:math';

import '../game_definition.dart';

enum Flip { ignored, first, match, miss }

/// Find the pairs before the turns run out.
class MatchGame {
  MatchGame(this.difficulty, int seed) : _random = Random(seed) {
    final kinds = List.generate(pictures, (i) => i)..shuffle(_random);
    cards = [
      for (final k in kinds.take(pairs)) ...[k, k],
    ]..shuffle(_random);
    places = List.generate(cards.length, (i) => i);
  }

  /// How many different pictures the view can draw.
  static const pictures = 18;

  final Difficulty difficulty;
  final Random _random;

  /// Picture on each card.
  late final List<int> cards;

  /// Where each card lies. Only changes on Master.
  late final List<int> places;
  final Set<int> found = {};
  final List<int> up = [];
  int turns = 0;
  int streak = 0;
  int bestStreak = 0;
  int score = 0;

  int get columns => const [3, 4, 4, 5][difficulty.index];
  int get pairs => const [6, 8, 12, 15][difficulty.index];
  int get rows => pairs * 2 ~/ columns;

  /// A flawless memory needs about 1.6 turns a pair.
  int get limit => (pairs * 2.5).round();
  int get left => limit - turns;
  bool get won => found.length == cards.length;
  bool get isOver => won || left <= 0 && up.isEmpty;

  double get performance => won
      ? (0.45 + 0.55 * (limit - turns) / (limit - pairs * 1.5)).clamp(0.45, 1.0)
      : 0.4 * found.length / cards.length;

  Flip flip(int card) {
    if (up.length == 2 || up.contains(card) || found.contains(card) || isOver) {
      return Flip.ignored;
    }
    up.add(card);
    if (up.length == 1) return Flip.first;
    turns++;
    if (cards[up[0]] != cards[up[1]]) {
      streak = 0;
      return Flip.miss;
    }
    streak++;
    bestStreak = max(bestStreak, streak);
    score += 50 * (difficulty.index + 1) + 25 * (streak - 1);
    found.addAll(up);
    up.clear();
    if (won) score += 20 * left;
    return Flip.match;
  }

  /// Turns a missed pair face down. On Master the two also trade places.
  void cover() {
    if (up.length != 2) return;
    final [a, b] = up;
    if (difficulty == Difficulty.master) {
      final place = places[a];
      places[a] = places[b];
      places[b] = place;
    }
    up.clear();
  }
}
