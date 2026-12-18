import 'progress.dart';

class Recommendation {
  const Recommendation(this.gameId, this.reason);
  final String gameId;
  final String reason;
}

/// Suggests one game, with the real reason it was chosen: an unplayed game
/// first, then one that has been neglected, then the weakest.
Recommendation recommend(
  Progress p,
  List<String> gameIds, {
  Set<String> exclude = const {},
}) {
  var pool = gameIds.where((id) => !exclude.contains(id)).toList();
  if (pool.isEmpty) pool = gameIds;

  for (final id in pool) {
    if (p.statsFor(id).plays == 0) {
      return Recommendation(id, "You haven't tried this one yet");
    }
  }
  int idle(String id) => p.statsFor(id).lastDay!.daysUntil(p.today);
  final stalest = pool.reduce((a, b) => idle(b) > idle(a) ? b : a);
  if (idle(stalest) >= 3) {
    return Recommendation(
      stalest,
      '${idle(stalest)} days since your last game',
    );
  }
  final weakest = pool.reduce(
    (a, b) => p.statsFor(b).rating < p.statsFor(a).rating ? b : a,
  );
  return Recommendation(weakest, 'Your lowest rating, most room to grow');
}
