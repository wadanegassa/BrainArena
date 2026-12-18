import '../games/game_definition.dart';
import 'play_record.dart';
import 'scoring.dart';
import 'streak.dart';

class GameStats {
  const GameStats({
    required this.plays,
    required this.wins,
    required this.best,
    required this.recent,
    required this.lastDay,
    required this.time,
  });

  static const empty = GameStats(
    plays: 0,
    wins: 0,
    best: {},
    recent: [],
    lastDay: null,
    time: Duration.zero,
  );

  final int plays;
  final int wins;
  final Map<Difficulty, int> best;

  /// Up to the last ten runs, oldest first.
  final List<PlayRecord> recent;
  final Day? lastDay;
  final Duration time;

  /// 0..100. The average of the best half of the recent runs, weighted by
  /// difficulty, so trying something hard and failing does not sink it.
  int get rating {
    if (recent.isEmpty) return 0;
    final values = [for (final r in recent) _runRating(r)]
      ..sort((a, b) => b.compareTo(a));
    final top = values.take((values.length / 2).ceil()).toList();
    return (top.reduce((a, b) => a + b) / top.length).round();
  }

  static double _runRating(PlayRecord r) {
    final ceiling = switch (r.difficulty) {
      Difficulty.easy => 40,
      Difficulty.medium => 60,
      Difficulty.hard => 80,
      Difficulty.master => 100,
    };
    return ceiling * (0.4 + 0.6 * r.performance);
  }
}

/// Everything the app shows about the player, derived from the play records.
class Progress {
  Progress._({
    required this.records,
    required this.today,
    required this.xp,
    required this.streak,
    required this.games,
    required this.activity,
    required this.dailyDone,
  });

  /// Oldest first.
  final List<PlayRecord> records;
  final Day today;
  final int xp;
  final Streak streak;
  final Map<String, GameStats> games;

  /// Runs finished per day.
  final Map<Day, int> activity;

  /// The best circuit run per day and game.
  final Map<Day, Map<String, PlayRecord>> dailyDone;

  late final Level level = Level.fromXp(xp);

  GameStats statsFor(String gameId) => games[gameId] ?? GameStats.empty;

  Duration get timePlayed =>
      games.values.fold(Duration.zero, (sum, g) => sum + g.time);

  int get sweeps => dailyDone.values.where((m) => m.length >= 3).length;

  /// Master opens with a win on Hard, per game.
  bool isUnlocked(String gameId, Difficulty d) =>
      d != Difficulty.master ||
      records.any(
        (r) =>
            r.gameId == gameId &&
            r.won &&
            r.difficulty.index >= Difficulty.hard.index,
      );

  factory Progress.from(List<PlayRecord> records, Day today) {
    var xp = 0;
    final activity = <Day, int>{};
    final daily = <Day, Map<String, PlayRecord>>{};
    final byGame = <String, List<PlayRecord>>{};
    for (final r in records) {
      xp += r.xp;
      activity.update(r.day, (n) => n + 1, ifAbsent: () => 1);
      byGame.putIfAbsent(r.gameId, () => []).add(r);
      if (r.dailyDay case final day?) {
        final done = daily.putIfAbsent(day, () => {});
        final old = done[r.gameId];
        if (old == null || r.score > old.score) done[r.gameId] = r;
      }
    }
    return Progress._(
      records: records,
      today: today,
      xp: xp,
      streak: Streak.from(activity.keys.toSet(), today),
      activity: activity,
      dailyDone: daily,
      games: {
        for (final MapEntry(key: id, value: runs) in byGame.entries)
          id: _stats(runs),
      },
    );
  }

  static GameStats _stats(List<PlayRecord> runs) {
    final best = <Difficulty, int>{};
    var wins = 0;
    var time = Duration.zero;
    for (final r in runs) {
      if (r.won) wins++;
      time += r.duration;
      if (r.score > (best[r.difficulty] ?? -1)) best[r.difficulty] = r.score;
    }
    return GameStats(
      plays: runs.length,
      wins: wins,
      best: best,
      recent: runs.sublist(runs.length > 10 ? runs.length - 10 : 0),
      lastDay: runs.last.day,
      time: time,
    );
  }
}
