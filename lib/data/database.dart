import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'database.g.dart';

@TableIndex(name: 'sessions_played_at', columns: {#playedAt})
class Sessions extends Table {
  TextColumn get id => text()();
  TextColumn get gameId => text()();
  IntColumn get difficulty => integer()();
  BoolColumn get won => boolean()();
  IntColumn get score => integer()();
  RealColumn get performance => real()();
  IntColumn get xp => integer()();
  IntColumn get durationMs => integer()();
  TextColumn get day => text()();
  TextColumn get dailyDay => text().nullable()();
  DateTimeColumn get playedAt => dateTime()();

  /// JSON object of game-specific numbers, such as hints used.
  TextColumn get metrics => text().withDefault(const Constant('{}'))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Unfinished games. One free-play slot per game, plus one per circuit day.
class SavedGames extends Table {
  TextColumn get gameId => text()();

  /// Empty for free play.
  TextColumn get dailyDay => text().withDefault(const Constant(''))();
  IntColumn get difficulty => integer()();
  IntColumn get seed => integer()();
  IntColumn get elapsedMs => integer()();
  TextColumn get state => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {gameId, dailyDay};
}

class Unlocks extends Table {
  TextColumn get achievementId => text()();
  DateTimeColumn get unlockedAt => dateTime()();

  @override
  Set<Column> get primaryKey => {achievementId};
}

@DriftDatabase(tables: [Sessions, SavedGames, Unlocks])
class ArenaDatabase extends _$ArenaDatabase {
  ArenaDatabase([QueryExecutor? executor])
    : super(executor ?? driftDatabase(name: 'brain_arena'));

  @override
  int get schemaVersion => 1;
}
