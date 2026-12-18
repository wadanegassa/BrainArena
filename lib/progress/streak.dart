import 'play_record.dart';

class Streak {
  const Streak({
    required this.current,
    required this.best,
    required this.restDays,
  });

  final int current;
  final int best;

  /// Missed days inside the current streak that were forgiven.
  final Set<Day> restDays;

  static const none = Streak(current: 0, best: 0, restDays: {});

  /// Counts days played. A single missed day is forgiven as a rest day, at most
  /// once every seven days, because losing a long streak to one bad evening is
  /// the moment people quit for good. Rest days do not add to the count.
  factory Streak.from(Set<Day> played, Day today) {
    if (played.isEmpty) return none;
    final days = played.toList()..sort((a, b) => a.iso.compareTo(b.iso));
    var count = 0;
    var best = 0;
    Day? previous;
    Day? lastRest;
    var rests = <Day>{};

    bool canRest(Day missed) =>
        lastRest == null || lastRest!.daysUntil(missed) >= 7;

    for (final day in days) {
      final gap = previous?.daysUntil(day);
      if (gap == 1) {
        count++;
      } else if (gap == 2 && canRest(previous!.plus(1))) {
        lastRest = previous.plus(1);
        rests.add(lastRest);
        count++;
      } else {
        count = 1;
        lastRest = null;
        rests = {};
      }
      if (count > best) best = count;
      previous = day;
    }

    final sinceLast = previous!.daysUntil(today);
    final alive =
        sinceLast <= 1 || (sinceLast == 2 && canRest(previous.plus(1)));
    if (!alive) return Streak(current: 0, best: best, restDays: const {});
    if (sinceLast == 2) rests.add(previous.plus(1));
    return Streak(current: count, best: best, restDays: rests);
  }
}
