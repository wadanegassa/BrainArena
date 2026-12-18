import '../games/game_definition.dart';

/// One finished run of one game.
///
/// The list of records is the single source of truth for progress: XP, level,
/// streak, records and statistics are all derived from it. Records are only
/// ever appended and carry a globally unique id, so two devices can later be
/// synced by taking the union of their records.
class PlayRecord {
  const PlayRecord({
    required this.id,
    required this.gameId,
    required this.difficulty,
    required this.won,
    required this.score,
    required this.performance,
    required this.xp,
    required this.duration,
    required this.day,
    required this.playedAt,
    this.dailyDay,
    this.metrics = const {},
  });

  final String id;
  final String gameId;
  final Difficulty difficulty;
  final bool won;
  final int score;

  /// 0..1, how well the run went relative to its difficulty.
  final double performance;
  final int xp;
  final Duration duration;

  /// The player's local calendar day. Stored rather than derived, so travelling
  /// across time zones never rewrites a streak.
  final Day day;
  final DateTime playedAt;

  /// Set when this run was part of that day's circuit.
  final Day? dailyDay;
  final Map<String, int> metrics;
}

/// A calendar day without a time or zone.
extension type const Day._(String iso) {
  factory Day.of(DateTime t) => Day._(
    '${t.year.toString().padLeft(4, '0')}-'
    '${t.month.toString().padLeft(2, '0')}-'
    '${t.day.toString().padLeft(2, '0')}',
  );

  /// Returns null unless [s] is a real `yyyy-MM-dd` date.
  static Day? tryParse(String? s) {
    if (s == null) return null;
    final t = DateTime.tryParse('${s}T00:00:00Z');
    if (t == null) return null;
    final d = Day.of(t);
    return d.iso == s ? d : null;
  }

  // UTC, so adding days is never thrown off by daylight saving.
  DateTime get _utc => DateTime.parse('${iso}T00:00:00Z');

  Day plus(int days) => Day.of(_utc.add(Duration(days: days)));
  int daysUntil(Day other) => other._utc.difference(_utc).inDays;

  /// 1 = Monday … 7 = Sunday.
  int get weekday => _utc.weekday;
  int get dayOfMonth => _utc.day;
  int get month => _utc.month;

  /// Days since the epoch; stable input for the daily rotation.
  int get ordinal => _utc.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
}
