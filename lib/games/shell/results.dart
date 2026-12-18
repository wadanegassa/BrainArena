import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/progress_repository.dart';
import '../../data/providers.dart';
import '../../progress/scoring.dart';
import '../game_definition.dart';
import '../registry.dart';
import 'game_host.dart';

class ResultView extends ConsumerWidget {
  const ResultView({
    super.key,
    required this.game,
    required this.difficulty,
    required this.outcome,
    required this.recorded,
    required this.failed,
    required this.onRetrySave,
    required this.onReplay,
    required this.onLeave,
  });

  final GameDefinition game;
  final Difficulty difficulty;
  final GameOutcome outcome;

  /// Null until the run is on disk.
  final RecordedRun? recorded;
  final bool failed;
  final VoidCallback onRetrySave;
  final VoidCallback onReplay;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.arena;
    final line = game.court.line;
    final r = recorded;

    GameDefinition? next;
    if (r?.record.dailyDay case final day?
        when day == ref.watch(todayProvider)) {
      final done = r!.after.dailyDone[day] ?? const {};
      next = ref
          .watch(circuitProvider)
          .gameIds
          .where((id) => !done.containsKey(id))
          .map(gameById)
          .nonNulls
          .firstOrNull;
    }

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Column(
            children: [
              Expanded(
                child: SoftEnd(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                    children: [
                      Court(
                        style: game.court.bare,
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(28, 34, 28, 30),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Semantics(
                                header: true,
                                liveRegion: true,
                                child: Text(
                                  outcome.headline,
                                  style: ArenaType.title.copyWith(color: line),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${game.name}, ${difficulty.label}',
                                style: ArenaType.small.copyWith(color: line),
                              ),
                              const SizedBox(height: 22),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  Expanded(
                                    child: TweenAnimationBuilder(
                                      tween: IntTween(
                                        begin: 0,
                                        end: outcome.score,
                                      ),
                                      duration: context.motion(900),
                                      curve: Curves.easeOutCubic,
                                      builder: (_, value, _) => FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.bottomLeft,
                                        child: Text(
                                          formatNumber(value),
                                          style: ArenaType.score(
                                            92,
                                          ).copyWith(color: line),
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 16),
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 14),
                                    child: Balls(
                                      ballsFor(
                                        won: outcome.won,
                                        performance: outcome.performance,
                                      ),
                                      size: 22,
                                      empty: line,
                                      rim: game.court.ballNeedsRim,
                                    ),
                                  ),
                                ],
                              ),
                              if (r != null && r.isNewBest)
                                Text(
                                  'New personal best',
                                  style: ArenaType.bodyStrong.copyWith(
                                    color: line,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (final (label, value) in outcome.facts)
                            Expanded(
                              child: MergeSemantics(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    FittedBox(
                                      fit: BoxFit.scaleDown,
                                      child: Text(
                                        value,
                                        style: ArenaType.score(30),
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      label,
                                      style: ArenaType.small.copyWith(
                                        color: c.muted,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      if (failed)
                        _SaveFailed(onRetry: onRetrySave)
                      else if (r != null)
                        _Rewards(r),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (next case final next?)
                      ArenaButton(
                        'Next: ${next.name}',
                        onTap: () => context.pushReplacement(
                          GameHost.path(next, day: r!.record.dailyDay),
                        ),
                      )
                    else
                      ArenaButton('Play again', onTap: onReplay),
                    const SizedBox(height: 10),
                    ArenaButton('Done', quiet: true, onTap: onLeave),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Rewards extends StatelessWidget {
  const _Rewards(this.run);
  final RecordedRun run;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final level = run.after.level;
    final id = run.record.gameId;
    final opensMaster =
        !run.before.isUnlocked(id, Difficulty.master) &&
        run.after.isUnlocked(id, Difficulty.master);
    final notes = [
      if (run.dailyBonus) 'Circuit bonus, $dailyBonusXp XP included',
      if (run.sweepBonus) 'Clean sweep, $sweepBonusXp XP more',
      if (run.after.streak.current > run.before.streak.current &&
          run.after.streak.current > 1)
        '${run.after.streak.current} days in a row',
      if (opensMaster) 'Master is now open',
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                run.leveledUp
                    ? 'Level ${level.number}, ${level.title}'
                    : 'Level ${level.number}',
                style: ArenaType.heading,
              ),
            ),
            Text('+${run.record.xp} XP', style: ArenaType.heading),
          ],
        ),
        const SizedBox(height: 10),
        LevelBar(
          from: run.leveledUp ? 0 : run.before.level.fraction,
          to: level.fraction,
        ),
        const SizedBox(height: 8),
        Text(
          '${level.needed - level.into} XP to level ${level.number + 1}',
          style: ArenaType.small.copyWith(color: c.muted),
        ),
        for (final note in notes)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Text(note, style: ArenaType.bodyStrong),
          ),
        for (final a in run.unlocked)
          Container(
            margin: const EdgeInsets.only(top: 14),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: c.surface,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Row(
              children: [
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    color: c.ball,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(a.name, style: ArenaType.heading),
                      Text(
                        a.goal,
                        style: ArenaType.small.copyWith(color: c.muted),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SaveFailed extends StatelessWidget {
  const _SaveFailed({required this.onRetry});
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        "This result couldn't be saved. Your device may be out of storage.",
        style: ArenaType.body.copyWith(color: context.arena.danger),
      ),
      const SizedBox(height: 12),
      ArenaButton('Try saving again', quiet: true, onTap: onRetry),
    ],
  );
}

/// XP within the level.
class LevelBar extends StatelessWidget {
  const LevelBar({super.key, this.from = 0, required this.to});

  final double from;
  final double to;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    return ExcludeSemantics(
      child: TweenAnimationBuilder(
        tween: Tween(begin: from, end: to),
        duration: context.motion(900),
        curve: Curves.easeOutCubic,
        builder: (_, t, _) => Container(
          height: 10,
          alignment: Alignment.centerLeft,
          decoration: ShapeDecoration(
            color: c.raised,
            shape: const StadiumBorder(),
          ),
          child: FractionallySizedBox(
            widthFactor: t.clamp(0.0, 1.0),
            child: DecoratedBox(
              decoration: ShapeDecoration(
                color: c.ink,
                shape: const StadiumBorder(),
              ),
              child: const SizedBox.expand(),
            ),
          ),
        ),
      ),
    );
  }
}
