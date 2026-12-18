import '../games/game_definition.dart';
import 'play_record.dart';

/// Three games a day. The week ramps: Monday is gentle, Sunday is not.
class DailyCircuit {
  const DailyCircuit({
    required this.day,
    required this.difficulty,
    required this.gameIds,
  });

  final Day day;
  final Difficulty difficulty;
  final List<String> gameIds;

  static const length = 3;

  factory DailyCircuit.forDay(Day day, List<String> allGameIds) {
    final n = allGameIds.length;
    // Step past today's games, so tomorrow brings three new ones where it
    // can, by a stride that still starts on every game in turn.
    var stride = length;
    while (stride.gcd(n) != 1) {
      stride++;
    }
    final start = day.ordinal * stride % n;
    return DailyCircuit(
      day: day,
      difficulty: switch (day.weekday) {
        DateTime.monday || DateTime.tuesday => Difficulty.easy,
        DateTime.wednesday ||
        DateTime.thursday ||
        DateTime.friday => Difficulty.medium,
        _ => Difficulty.hard,
      },
      gameIds: [
        for (var i = 0; i < length && i < n; i++) allGameIds[(start + i) % n],
      ],
    );
  }

  /// The same day and game always give the same puzzle.
  static int seedFor(Day day, String gameId) {
    var hash = 0x811c9dc5;
    for (final unit in '${day.iso}/$gameId'.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    return hash & 0x7fffffff;
  }
}
