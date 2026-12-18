import 'dart:math';

import '../game_definition.dart';

class RecallRound {
  const RecallRound({
    required this.grid,
    required this.tiles,
    required this.quarterTurns,
  });

  final int grid;
  final Set<int> tiles;

  /// How far the court turns before the answer.
  final int quarterTurns;

  Duration get showFor => Duration(milliseconds: 700 + 260 * tiles.length);
}

/// Ten rounds, three misses. One more tile after each success and one fewer
/// after a miss, so it settles at the edge of what the player can hold.
class RecallGame {
  RecallGame(this.difficulty, int seed) : _random = Random(seed) {
    _next();
  }

  static const rounds = 10;
  static const lives = 3;

  final Difficulty difficulty;
  final Random _random;

  late RecallRound round;
  final Set<int> found = {};
  int number = 0;
  int misses = 0;
  int score = 0;
  int longest = 0;
  int recalled = 0;

  int get grid => const [4, 5, 5, 6][difficulty.index];
  int get firstLength => const [3, 4, 4, 5][difficulty.index];
  late int _length = firstLength;

  bool get isOver => misses >= lives || number > rounds;
  bool get won => misses < lives && number > rounds;

  void _next() {
    number++;
    found.clear();
    final cells = List.generate(grid * grid, (i) => i)..shuffle(_random);
    round = RecallRound(
      grid: grid,
      tiles: cells.take(_length).toSet(),
      quarterTurns: switch (difficulty) {
        Difficulty.hard => _random.nextBool() ? 1 : -1,
        Difficulty.master => const [1, -1, 2][_random.nextInt(3)],
        _ => 0,
      },
    );
  }

  RecallTap tap(int cell) {
    if (found.contains(cell)) return RecallTap.ignored;
    if (!round.tiles.contains(cell)) {
      misses++;
      return RecallTap.miss;
    }
    found.add(cell);
    if (found.length < round.tiles.length) return RecallTap.hit;
    score += 20 * _length + (round.quarterTurns == 0 ? 0 : 10 * _length);
    recalled++;
    longest = max(longest, _length);
    return RecallTap.complete;
  }

  /// Moves on after a completed or missed round.
  void advance({required bool success}) {
    _length = success
        ? min(_length + 1, grid * grid ~/ 2)
        : max(3, _length - 1);
    _next();
  }

  double get performance => (recalled / rounds).clamp(0.0, 1.0);
}

enum RecallTap { hit, complete, miss, ignored }
