import 'dart:math';

import '../games/game_definition.dart';
import '../games/registry.dart';
import 'play_record.dart';
import 'progress.dart';
import 'scoring.dart';

class Achievement {
  const Achievement(this.id, this.name, this.goal, this.target, this.measure);

  final String id;
  final String name;
  final String goal;
  final int target;

  /// Current value towards [target]. Pure, so progress can always be shown.
  final int Function(Progress p) measure;

  int valueIn(Progress p) => min(measure(p), target);
  bool isMetBy(Progress p) => measure(p) >= target;
}

int _metric(Progress p, String gameId, String key) => p.records
    .where((r) => r.gameId == gameId)
    .fold(0, (best, r) => max(best, r.metrics[key] ?? 0));

int _count(Progress p, String gameId, bool Function(PlayRecord r) test) =>
    p.records.where((r) => r.gameId == gameId && test(r)).length;

final achievements = <Achievement>[
  Achievement(
    'first',
    'Opening serve',
    'Finish your first game',
    1,
    (p) => p.records.length,
  ),
  Achievement(
    'tour',
    'Grand tour',
    'Play every court',
    games.length,
    (p) => games.where((g) => p.statsFor(g.id).plays > 0).length,
  ),
  Achievement(
    'allround',
    'All-rounder',
    'Win a game in each of the seven skills',
    GameCategory.values.length,
    (p) => GameCategory.values
        .where((c) => gamesIn(c).any((g) => p.statsFor(g.id).wins > 0))
        .length,
  ),
  Achievement(
    'streak3',
    'Warmed up',
    'Reach a 3-day streak',
    3,
    (p) => p.streak.best,
  ),
  Achievement(
    'streak7',
    'Full week',
    'Reach a 7-day streak',
    7,
    (p) => p.streak.best,
  ),
  Achievement(
    'streak30',
    'Season ticket',
    'Reach a 30-day streak',
    30,
    (p) => p.streak.best,
  ),
  Achievement(
    'sweep1',
    'Clean sweep',
    'Finish all three games in a circuit',
    1,
    (p) => p.sweeps,
  ),
  Achievement(
    'sweep10',
    'Broom cupboard',
    'Finish ten full circuits',
    10,
    (p) => p.sweeps,
  ),
  Achievement(
    'plays50',
    'Regular',
    'Finish 50 games',
    50,
    (p) => p.records.length,
  ),
  Achievement(
    'three10',
    'Triple ten',
    'Earn three balls ten times',
    10,
    (p) => p.records
        .where((r) => ballsFor(won: r.won, performance: r.performance) == 3)
        .length,
  ),
  Achievement(
    'sudokuPure',
    'No assistance',
    'Solve a Hard Sudoku without a hint',
    1,
    (p) {
      return p.records
          .where(
            (r) =>
                r.gameId == 'sudoku' &&
                r.difficulty.index >= Difficulty.hard.index &&
                r.metrics['hints'] == 0,
          )
          .length;
    },
  ),
  Achievement(
    'ricochet10',
    'Perfect angles',
    'Call all ten shots in one Ricochet game',
    10,
    (p) => _metric(p, 'ricochet', 'correct'),
  ),
  Achievement(
    'recall9',
    'Nine in mind',
    'Recall a nine-tile pattern',
    9,
    (p) => _metric(p, 'recall', 'tiles'),
  ),
  Achievement(
    'sprint20',
    'Unbroken',
    'Hit a 20-answer run in Math Sprint',
    20,
    (p) => _metric(p, 'sprint', 'combo'),
  ),
  Achievement(
    'minesClean',
    'Light feet',
    'Clear a Hard minefield without stepping on a mine',
    1,
    (p) => _count(
      p,
      'mines',
      (r) =>
          r.won &&
          r.difficulty.index >= Difficulty.hard.index &&
          r.metrics['hit'] == 0,
    ),
  ),
  Achievement(
    'gridPure',
    'Beyond doubt',
    'Solve a Hard Logic Grid without a hint',
    1,
    (p) => _count(
      p,
      'grid',
      (r) =>
          r.won &&
          r.difficulty.index >= Difficulty.hard.index &&
          r.metrics['hints'] == 0,
    ),
  ),
  Achievement(
    'pairs5',
    'Photographic',
    'Find five pairs in a row in Memory Match',
    5,
    (p) => _metric(p, 'pairs', 'streak'),
  ),
  Achievement(
    'blocks3',
    'Full clearance',
    'Clear three lines at once in Block Puzzle',
    3,
    (p) => _metric(p, 'blocks', 'clear'),
  ),
  Achievement(
    'merge2048',
    'Two to the eleventh',
    'Make the 2048 tile in Number Merge',
    2048,
    (p) => _metric(p, 'merge', 'tile'),
  ),
  Achievement(
    'touchFast',
    'Quick hands',
    'Win First Touch on Hard with five faults or fewer',
    1,
    (p) => _count(
      p,
      'touch',
      (r) =>
          r.won &&
          r.difficulty.index >= Difficulty.hard.index &&
          (r.metrics['faults'] ?? 99) <= 5,
    ),
  ),
  Achievement(
    'chessClean',
    'Best by test',
    'Solve five chess puzzles without a wrong move',
    1,
    (p) => _count(p, 'chess', (r) => r.won && r.metrics['clean'] == 5),
  ),
  Achievement(
    'words100',
    'Well read',
    'Find, unscramble or complete 100 words',
    100,
    (p) => p.records.fold(0, (n, r) => n + (r.metrics['words'] ?? 0)),
  ),
  Achievement(
    'picturePure',
    'Fine lines',
    'Finish a Hard Picture Cross without a mistake',
    1,
    (p) => _count(
      p,
      'picture',
      (r) =>
          r.won &&
          r.difficulty.index >= Difficulty.hard.index &&
          r.metrics['misses'] == 0 &&
          r.metrics['hints'] == 0,
    ),
  ),
  Achievement(
    'echo8',
    'Second hearing',
    'Repeat a run of eight in Echo',
    8,
    (p) => _metric(p, 'echo', 'longest'),
  ),
  Achievement(
    'digits9',
    'Directory enquiries',
    'Recall a nine-digit Long Number',
    9,
    (p) => _metric(p, 'digits', 'longest'),
  ),
  Achievement(
    'target5',
    'Bullseye',
    'Hit all five targets in Make the Number',
    5,
    (p) => _metric(p, 'target', 'solved'),
  ),
  Achievement(
    'five3',
    'Three is plenty',
    'Find a Five Letters word in three guesses or fewer',
    1,
    (p) => _count(p, 'five', (r) => r.won && (r.metrics['guesses'] ?? 9) <= 3),
  ),
  Achievement(
    'clash20',
    'Level-headed',
    'Answer 20 in a row in Colour Clash',
    20,
    (p) => _metric(p, 'clash', 'combo'),
  ),
  Achievement(
    'huntFast',
    'Needle, meet haystack',
    'Finish a Medium Number Hunt in 35 seconds',
    1,
    (p) => _count(
      p,
      'hunt',
      (r) =>
          r.won &&
          r.difficulty == Difficulty.medium &&
          (r.metrics['seconds'] ?? 99) <= 35,
    ),
  ),
  Achievement(
    'rivals',
    'Giant killer',
    'Beat a Hard opponent at Four in a Row and at Reversi',
    2,
    (p) => ['four', 'reversi']
        .where(
          (id) =>
              _count(
                p,
                id,
                (r) => r.won && r.difficulty.index >= Difficulty.hard.index,
              ) >
              0,
        )
        .length,
  ),
  Achievement(
    'lightPure',
    'Even-handed',
    'Solve a Hard Light and Dark without a hint',
    1,
    (p) => _count(
      p,
      'light',
      (r) =>
          r.won &&
          r.difficulty.index >= Difficulty.hard.index &&
          r.metrics['hints'] == 0,
    ),
  ),
  Achievement(
    'backClean',
    'Total hindsight',
    'Finish Look Back without a miss on Medium or above',
    1,
    (p) => _count(
      p,
      'back',
      (r) =>
          r.won &&
          r.difficulty.index >= Difficulty.medium.index &&
          r.metrics['misses'] == 0,
    ),
  ),
  Achievement(
    'weigh15',
    'On balance',
    'Get all fifteen right in Weigh It Up',
    15,
    (p) => _metric(p, 'weigh', 'correct'),
  ),
  Achievement(
    'turned12',
    'Through the looking glass',
    'Get all twelve right in Turned or Flipped',
    12,
    (p) => _metric(p, 'turned', 'correct'),
  ),
  Achievement(
    'eyeClean',
    'Unblinking',
    'Finish Eye on the Ball without a miss',
    1,
    (p) => _count(p, 'eye', (r) => r.won && r.metrics['misses'] == 0),
  ),
  Achievement(
    'boxes7',
    'Boxed in',
    'Win Dots and Boxes by seven or more',
    7,
    (p) => _metric(p, 'boxes', 'lead'),
  ),
  Achievement(
    'master',
    'Centre court',
    'Win any game on Master',
    1,
    (p) => p.records
        .where((r) => r.won && r.difficulty == Difficulty.master)
        .length,
  ),
];
