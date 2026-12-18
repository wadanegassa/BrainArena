import '../games/game_definition.dart';

const dailyBonusXp = 25;
const sweepBonusXp = 50;

int baseXp(Difficulty d) => switch (d) {
  Difficulty.easy => 20,
  Difficulty.medium => 35,
  Difficulty.hard => 55,
  Difficulty.master => 80,
};

/// Finishing always earns at least half the base, so a hard loss still beats
/// an easy stroll's minimum and nobody is punished for aiming up.
int runXp(Difficulty d, double performance) =>
    (baseXp(d) * (0.5 + performance.clamp(0.0, 1.0))).round();

/// Balls out of three shown on the result screen.
int ballsFor({required bool won, required double performance}) {
  if (!won) return 0;
  if (performance >= 0.85) return 3;
  if (performance >= 0.55) return 2;
  return 1;
}

class Level {
  const Level(this.number, this.into, this.needed);

  final int number;

  /// XP earned inside this level, and XP the level takes in total.
  final int into;
  final int needed;

  double get fraction => into / needed;

  static int costOf(int level) => 80 + 40 * (level - 1);

  factory Level.fromXp(int xp) {
    var level = 1;
    var rest = xp;
    while (rest >= costOf(level)) {
      rest -= costOf(level);
      level++;
    }
    return Level(level, rest, costOf(level));
  }

  String get title => switch (number) {
    < 3 => 'Newcomer',
    < 6 => 'Challenger',
    < 10 => 'Contender',
    < 15 => 'Seeded',
    < 22 => 'Finalist',
    < 30 => 'Champion',
    _ => 'Hall of Fame',
  };
}
