import 'package:brain_arena/data/progress_repository.dart';
import 'package:brain_arena/games/game_definition.dart';
import 'package:brain_arena/games/registry.dart';
import 'package:brain_arena/progress/achievements.dart';
import 'package:brain_arena/progress/daily.dart';
import 'package:brain_arena/progress/play_record.dart';
import 'package:brain_arena/progress/progress.dart';
import 'package:brain_arena/progress/recommendation.dart';
import 'package:brain_arena/progress/scoring.dart';
import 'package:brain_arena/progress/streak.dart';
import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';

import 'support.dart';

const ids = ['sudoku', 'ricochet', 'recall', 'sprint'];
Day d(String s) => Day.tryParse(s)!;
Set<Day> days(List<int> december) => {
  for (final n in december) d('2026-12-${'$n'.padLeft(2, '0')}'),
};

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('Day', () {
    test('crosses months, leap days and daylight saving', () {
      expect(d('2026-12-31').plus(1), d('2027-01-01'));
      expect(d('2028-02-28').plus(1), d('2028-02-29'));
      expect(d('2026-03-28').daysUntil(d('2026-03-30')), 2);
    });
    test('rejects what is not a date', () {
      for (final s in [null, '', 'x', '2026-02-30', '2026-1-1']) {
        expect(Day.tryParse(s), isNull, reason: s);
      }
    });
  });

  group('Streak', () {
    final today = d('2026-12-18');
    int current(List<int> list) => Streak.from(days(list), today).current;

    test('counts days, and waits for today', () {
      expect(current([]), 0);
      expect(current([18]), 1);
      expect(current([16, 17, 18]), 3);
      expect(current([16, 17]), 2);
    });
    test('one missed day is forgiven, two are not', () {
      final s = Streak.from(days([14, 15, 17, 18]), today);
      expect(s.current, 4);
      expect(s.restDays, days([16]));
      expect(current([13, 14, 17, 18]), 2);
      expect(current([14, 15, 16]), 3);
      expect(current([14, 15]), 0);
    });
    test('only one rest day a week', () {
      expect(current([14, 16, 18]), 1 + 0);
      expect(current([5, 6, 8, 9, 10, 11, 12, 13, 14, 16, 17, 18]), 12);
    });
    test('remembers the best after it breaks', () {
      final s = Streak.from(days([1, 2, 3, 4, 18]), today);
      expect((s.current, s.best), (1, 4));
    });
  });

  group('Daily circuit', () {
    test('three different games, every game comes round, stable seeds', () {
      final seen = <String>{};
      for (var i = 0; i < 8; i++) {
        final c = DailyCircuit.forDay(d('2026-12-18').plus(i), ids);
        expect(c.gameIds.toSet(), hasLength(3));
        seen.addAll(c.gameIds);
      }
      expect(seen, ids.toSet());
      final day = d('2026-12-18');
      expect(
        DailyCircuit.seedFor(day, 'sudoku'),
        DailyCircuit.seedFor(day, 'sudoku'),
      );
      expect(
        DailyCircuit.seedFor(day, 'sudoku'),
        isNot(DailyCircuit.seedFor(day.plus(1), 'sudoku')),
      );
    });
    test('the week ramps up', () {
      Difficulty on(String day) => DailyCircuit.forDay(d(day), ids).difficulty;
      expect(on('2026-12-14'), Difficulty.easy);
      expect(on('2026-12-18'), Difficulty.medium);
      expect(on('2026-12-20'), Difficulty.hard);
    });
  });

  group('Registry', () {
    final all = [for (final g in games) g.id];

    test('ids are unique and every game is fully described', () {
      expect(all.toSet(), hasLength(all.length));
      for (final g in games) {
        expect(g.difficultyNotes.keys.toSet(), Difficulty.values.toSet());
        expect(g.rules, hasLength(2), reason: g.name);
        // One paint per skill is what makes the colours mean something.
        expect(g.court.paint, gamesIn(g.category).first.court.paint);
      }
      expect(GameCategory.values.every((c) => gamesIn(c).isNotEmpty), isTrue);
    });

    test('a circuit mixes skills, repeats nothing from yesterday, and every '
        'game comes round evenly', () {
      final count = <String, int>{};
      Set<String> yesterday = {};
      for (var i = 0; i < all.length; i++) {
        final c = DailyCircuit.forDay(d('2026-12-18').plus(i), all);
        final skills = {for (final id in c.gameIds) gameById(id)!.category};
        expect(skills, hasLength(3), reason: '${c.gameIds}');
        expect(c.gameIds.toSet().intersection(yesterday), isEmpty);
        yesterday = c.gameIds.toSet();
        for (final id in c.gameIds) {
          count.update(id, (n) => n + 1, ifAbsent: () => 1);
        }
      }
      expect(count.values.toSet(), {3});
      expect(count, hasLength(all.length));
    });

    test('achievements have unique ids and start unearned', () {
      final fresh = Progress.from(const [], d('2026-12-18'));
      expect({
        for (final a in achievements) a.id,
      }, hasLength(achievements.length));
      for (final a in achievements) {
        expect(a.valueIn(fresh), 0, reason: a.id);
      }
    });

    test('All-rounder needs a win in every skill', () {
      final a = achievements.firstWhere((a) => a.id == 'allround');
      final wins = [
        for (final c in GameCategory.values) play(gamesIn(c).first.id),
      ];
      Progress p(List<PlayRecord> r) => Progress.from(r, d('2026-12-18'));
      expect(a.isMetBy(p(wins)), isTrue);
      expect(a.isMetBy(p(wins.skip(1).toList())), isFalse);
    });
  });

  test('levels consume XP exactly', () {
    expect(Level.fromXp(0).number, 1);
    expect(Level.fromXp(79).number, 1);
    final two = Level.fromXp(80);
    expect((two.number, two.into, two.needed), (2, 0, 120));
    expect(Level.fromXp(200).number, 3);
  });

  test('Master opens with a Hard win in the same game', () {
    Progress p(PlayRecord r) => Progress.from([r], d('2026-12-18'));
    final hard = play('sprint', difficulty: Difficulty.hard);
    expect(p(hard).isUnlocked('sprint', Difficulty.master), isTrue);
    expect(p(hard).isUnlocked('sudoku', Difficulty.master), isFalse);
    final lost = play('sprint', difficulty: Difficulty.hard, won: false);
    expect(p(lost).isUnlocked('sprint', Difficulty.master), isFalse);
  });

  test('recommends the untried, then the neglected, then the weakest', () {
    final today = d('2026-12-18');
    String pick(List<PlayRecord> r) =>
        recommend(Progress.from(r, today), ids).gameId;
    expect(pick([play('sudoku')]), 'ricochet');
    expect(
      pick([
        play('sudoku'),
        play('ricochet'),
        play('recall', day: '2026-12-10'),
        play('sprint'),
      ]),
      'recall',
    );
    expect(
      pick([
        play('sudoku'),
        play('ricochet'),
        play('recall'),
        play('sprint', performance: 0.1),
      ]),
      'sprint',
    );
  });

  group('Repository', () {
    late ProgressRepository repo;
    late DateTime now;
    const outcome = GameOutcome(
      won: true,
      score: 500,
      performance: 1,
      headline: '',
      metrics: {'hints': 0},
    );
    setUp(() {
      final db = memoryDatabase();
      addTearDown(db.close);
      now = testNow;
      repo = ProgressRepository(db, now: () => now);
    });
    Future<RecordedRun> record(
      String id, {
      bool daily = false,
      int score = 500,
    }) => repo.record(
      gameId: id,
      difficulty: Difficulty.medium,
      outcome: GameOutcome(
        won: true,
        score: score,
        performance: outcome.performance,
        headline: '',
        metrics: outcome.metrics,
      ),
      duration: const Duration(minutes: 3),
      dailyDay: daily ? Day.of(now) : null,
    );

    test('records a run, its XP and its unlocks once', () async {
      final first = await record('sudoku');
      expect(first.record.xp, runXp(Difficulty.medium, 1));
      expect(first.unlocked.map((a) => a.id), ['first']);
      expect(first.isNewBest, isFalse);
      now = now.add(const Duration(minutes: 5));
      final second = await record('sudoku', score: 600);
      expect(second.unlocked, isEmpty);
      expect(second.isNewBest, isTrue);
      final stored = await repo.watchRecords().first;
      expect(stored.map((r) => r.score), [500, 600]);
      expect(stored.first.metrics, {'hints': 0});
      expect(stored.first.duration, const Duration(minutes: 3));
    });

    test(
      'circuit bonuses are paid once, the sweep on the third game',
      () async {
        final a = await record('sudoku', daily: true);
        final again = await record('sudoku', daily: true);
        final b = await record('ricochet', daily: true);
        final c = await record('recall', daily: true);
        expect([a, again, b, c].map((r) => r.dailyBonus), [
          true,
          false,
          true,
          true,
        ]);
        expect([a, again, b, c].map((r) => r.sweepBonus), [
          false,
          false,
          false,
          true,
        ]);
        expect(
          c.record.xp,
          runXp(Difficulty.medium, 1) + dailyBonusXp + sweepBonusXp,
        );
        expect(c.unlocked.map((a) => a.id), contains('sweep1'));
      },
    );

    test(
      'saves have one slot each and finishing clears only its own',
      () async {
        SavedRun save(Day? day, int n) => SavedRun(
          gameId: 'sudoku',
          difficulty: Difficulty.hard,
          seed: 1,
          elapsed: Duration(seconds: n),
          state: {'n': n},
          dailyDay: day,
        );
        final today = Day.of(now);
        await repo.save(save(null, 1));
        await repo.save(save(null, 2));
        await repo.save(save(today, 3));
        await repo.save(save(today.plus(-1), 4));
        await repo.dropStaleSaves(today);
        var saves = await repo.watchSaves().first;
        expect(saves.map((s) => s.state['n']).toSet(), {2, 3});
        await record('sudoku', daily: true);
        saves = await repo.watchSaves().first;
        expect(saves.single.state, {'n': 2});
        expect(saves.single.dailyDay, isNull);
      },
    );

    test('erasing leaves nothing behind', () async {
      await record('sudoku');
      await repo.eraseEverything();
      expect(await repo.watchRecords().first, isEmpty);
      expect(await repo.watchUnlocks().first, isEmpty);
    });
  });
}
