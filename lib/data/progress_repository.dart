import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../games/game_definition.dart';
import '../progress/achievements.dart';
import '../progress/daily.dart';
import '../progress/play_record.dart';
import '../progress/progress.dart';
import '../progress/scoring.dart';
import 'database.dart';

class SavedRun {
  const SavedRun({
    required this.gameId,
    required this.difficulty,
    required this.seed,
    required this.elapsed,
    required this.state,
    this.dailyDay,
  });

  final String gameId;
  final Difficulty difficulty;
  final int seed;
  final Duration elapsed;
  final Map<String, dynamic> state;
  final Day? dailyDay;
}

/// What changed when a run was recorded; drives the result screen.
class RecordedRun {
  const RecordedRun({
    required this.record,
    required this.before,
    required this.after,
    required this.unlocked,
    required this.dailyBonus,
    required this.sweepBonus,
  });

  final PlayRecord record;
  final Progress before;
  final Progress after;
  final List<Achievement> unlocked;
  final bool dailyBonus;
  final bool sweepBonus;

  bool get isNewBest {
    final old = before.statsFor(record.gameId).best[record.difficulty];
    return old != null && record.score > old;
  }

  bool get leveledUp => after.level.number > before.level.number;
}

class ProgressRepository {
  ProgressRepository(this._db, {required this._now});

  final ArenaDatabase _db;
  final DateTime Function() _now;

  Stream<List<PlayRecord>> watchRecords() =>
      _recordsQuery().watch().map((rows) => rows.map(_toRecord).toList());

  SimpleSelectStatement<$SessionsTable, Session> _recordsQuery() =>
      _db.select(_db.sessions)..orderBy([
        (s) => OrderingTerm.asc(s.playedAt),
        (s) => OrderingTerm.asc(s.id),
      ]);

  Stream<Map<String, DateTime>> watchUnlocks() => _db
      .select(_db.unlocks)
      .watch()
      .map((rows) => {for (final r in rows) r.achievementId: r.unlockedAt});

  /// Writes the run, its unlocks and the cleared save slot as one transaction,
  /// so a crash can never award XP twice or leave a finished game resumable.
  Future<RecordedRun> record({
    required String gameId,
    required Difficulty difficulty,
    required GameOutcome outcome,
    required Duration duration,
    Day? dailyDay,
  }) {
    return _db.transaction(() async {
      final now = _now();
      final today = Day.of(now);
      final records = (await _recordsQuery().get()).map(_toRecord).toList();
      final before = Progress.from(records, today);

      final doneToday = before.dailyDone[dailyDay] ?? const {};
      final dailyBonus = dailyDay != null && !doneToday.containsKey(gameId);
      final sweepBonus =
          dailyBonus && doneToday.length + 1 == DailyCircuit.length;
      final performance = outcome.performance.clamp(0.0, 1.0).toDouble();

      final record = PlayRecord(
        id: const Uuid().v4(),
        gameId: gameId,
        difficulty: difficulty,
        won: outcome.won,
        score: outcome.score,
        performance: performance,
        xp:
            runXp(difficulty, performance) +
            (dailyBonus ? dailyBonusXp : 0) +
            (sweepBonus ? sweepBonusXp : 0),
        duration: duration,
        day: today,
        dailyDay: dailyDay,
        playedAt: now,
        metrics: outcome.metrics,
      );
      await _db
          .into(_db.sessions)
          .insert(
            SessionsCompanion.insert(
              id: record.id,
              gameId: gameId,
              difficulty: difficulty.index,
              won: record.won,
              score: record.score,
              performance: performance,
              xp: record.xp,
              durationMs: duration.inMilliseconds,
              day: today.iso,
              dailyDay: Value(dailyDay?.iso),
              playedAt: now,
              metrics: Value(jsonEncode(outcome.metrics)),
            ),
          );

      final after = Progress.from([...records, record], today);
      final owned = {
        for (final u in await _db.select(_db.unlocks).get()) u.achievementId,
      };
      final unlocked = [
        for (final a in achievements)
          if (!owned.contains(a.id) && a.isMetBy(after)) a,
      ];
      for (final a in unlocked) {
        await _db
            .into(_db.unlocks)
            .insert(
              UnlocksCompanion.insert(achievementId: a.id, unlockedAt: now),
            );
      }
      await clearSave(gameId, dailyDay);

      return RecordedRun(
        record: record,
        before: before,
        after: after,
        unlocked: unlocked,
        dailyBonus: dailyBonus,
        sweepBonus: sweepBonus,
      );
    });
  }

  Stream<List<SavedRun>> watchSaves() {
    final query = _db.select(_db.savedGames)
      ..orderBy([(s) => OrderingTerm.desc(s.updatedAt)]);
    return query.watch().map((rows) => rows.map(_toSave).nonNulls.toList());
  }

  Future<void> save(SavedRun run) => _db
      .into(_db.savedGames)
      .insertOnConflictUpdate(
        SavedGamesCompanion.insert(
          gameId: run.gameId,
          dailyDay: Value(run.dailyDay?.iso ?? ''),
          difficulty: run.difficulty.index,
          seed: run.seed,
          elapsedMs: run.elapsed.inMilliseconds,
          state: jsonEncode(run.state),
          updatedAt: _now(),
        ),
      );

  Future<void> clearSave(String gameId, Day? dailyDay) =>
      (_db.delete(_db.savedGames)..where(
            (s) =>
                s.gameId.equals(gameId) &
                s.dailyDay.equals(dailyDay?.iso ?? ''),
          ))
          .go();

  /// Circuit saves are only reachable on their own day.
  Future<void> dropStaleSaves(Day today) => (_db.delete(
    _db.savedGames,
  )..where((s) => s.dailyDay.isNotIn(['', today.iso]))).go();

  Future<void> eraseEverything() => _db.transaction(() async {
    await _db.delete(_db.sessions).go();
    await _db.delete(_db.savedGames).go();
    await _db.delete(_db.unlocks).go();
  });

  static Difficulty _difficulty(int index) =>
      Difficulty.values[index.clamp(0, Difficulty.values.length - 1)];

  static PlayRecord _toRecord(Session s) => PlayRecord(
    id: s.id,
    gameId: s.gameId,
    difficulty: _difficulty(s.difficulty),
    won: s.won,
    score: s.score,
    performance: s.performance,
    xp: s.xp,
    duration: Duration(milliseconds: s.durationMs),
    day: Day.tryParse(s.day) ?? Day.of(s.playedAt),
    dailyDay: Day.tryParse(s.dailyDay),
    playedAt: s.playedAt,
    metrics: _metrics(s.metrics),
  );

  static Map<String, int> _metrics(String source) {
    try {
      return (jsonDecode(source) as Map<String, dynamic>).cast<String, int>();
    } on Object {
      return const {};
    }
  }

  /// A save that cannot be read is dropped rather than crashing the home page.
  static SavedRun? _toSave(SavedGame s) {
    try {
      return SavedRun(
        gameId: s.gameId,
        difficulty: _difficulty(s.difficulty),
        seed: s.seed,
        elapsed: Duration(milliseconds: s.elapsedMs),
        state: jsonDecode(s.state) as Map<String, dynamic>,
        dailyDay: Day.tryParse(s.dailyDay),
      );
    } on Object {
      return null;
    }
  }
}
