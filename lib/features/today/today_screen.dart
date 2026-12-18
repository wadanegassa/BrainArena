import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/progress_repository.dart';
import '../../data/providers.dart';
import '../../games/game_definition.dart';
import '../../games/registry.dart';
import '../../games/shell/game_host.dart';
import '../../progress/play_record.dart';
import '../../progress/progress.dart';
import '../../progress/recommendation.dart';
import '../../progress/scoring.dart';
import '../names.dart';

class TodayScreen extends ConsumerWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.arena;
    final circuit = ref.watch(circuitProvider);
    final progress = ref.watch(progressProvider);
    final done = progress.dailyDone[circuit.day] ?? const {};
    final nextUp = circuit.gameIds
        .where((id) => !done.containsKey(id))
        .firstOrNull;
    final saves = ref.watch(savesProvider).value ?? const <SavedRun>[];
    final freeSave = saves.where((s) => s.dailyDay == null).firstOrNull;
    final pick = recommend(
      progress,
      [for (final g in games) g.id],
      // With the circuit still open, suggest what it leaves out.
      exclude: nextUp == null ? const {} : circuit.gameIds.toSet(),
    );

    return PageBody(
      maxWidth: 1040,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(
                    header: true,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        weekdayNames[circuit.day.weekday - 1],
                        style: ArenaType.display,
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    nextUp == null
                        ? "Circuit swept. Tomorrow's opens at midnight."
                        : '${circuit.difficulty.label} circuit, '
                              '${done.length} of ${circuit.gameIds.length} done',
                    style: ArenaType.body.copyWith(color: c.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Pressable(
              label: 'Level ${progress.level.number}',
              onTap: () => context.go('/you'),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: ShapeDecoration(
                  color: c.surface,
                  shape: const StadiumBorder(),
                ),
                child: Text(
                  'Level ${progress.level.number}',
                  style: ArenaType.bodyStrong,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        _Week(progress),
        const SizedBox(height: 20),
        TwoColumns(
          main: [
            for (final id in circuit.gameIds)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _CircuitCourt(
                  game: gameById(id)!,
                  day: circuit.day,
                  difficulty: circuit.difficulty,
                  result: done[id],
                  open: id == nextUp,
                  started: saves.any(
                    (s) => s.gameId == id && s.dailyDay == circuit.day,
                  ),
                ),
              ),
          ],
          side: [
            if (!isWide(context)) const SizedBox(height: 22),
            if (freeSave != null && gameById(freeSave.gameId) != null) ...[
              Text('Unfinished', style: ArenaType.heading),
              const SizedBox(height: 10),
              GameRow(
                game: gameById(freeSave.gameId)!,
                detail:
                    '${freeSave.difficulty.label}, '
                    '${formatClock(freeSave.elapsed)} played',
                from: 'continue',
              ),
              const SizedBox(height: 24),
            ],
            Text('Also worth a game', style: ArenaType.heading),
            const SizedBox(height: 10),
            GameRow(
              game: gameById(pick.gameId)!,
              detail: pick.reason,
              from: 'pick',
            ),
          ],
        ),
      ],
    );
  }
}

/// This week, a ball for every day played.
class _Week extends StatelessWidget {
  const _Week(this.progress);
  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final today = progress.today;
    final monday = today.plus(1 - today.weekday);
    final streak = progress.streak;
    final playedToday = progress.activity.containsKey(today);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              for (var i = 0; i < 7; i++)
                Builder(
                  builder: (context) {
                    final day = monday.plus(i);
                    final played = progress.activity.containsKey(day);
                    final rest = streak.restDays.contains(day);
                    final isToday = day == today;
                    return Column(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: played ? c.ball : null,
                            border: played
                                ? null
                                : Border.all(
                                    color: isToday ? c.ink : c.line,
                                    width: isToday ? 2 : 1.5,
                                  ),
                          ),
                          child: rest
                              ? Container(
                                  width: 10,
                                  height: 2.5,
                                  color: c.muted,
                                )
                              : null,
                        ),
                        const SizedBox(height: 5),
                        Text(
                          weekdayNames[i].substring(0, 1),
                          style: ArenaType.small.copyWith(
                            color: isToday ? c.ink : c.muted,
                          ),
                        ),
                      ],
                    );
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text(switch (streak.current) {
          0 => 'Finish a game to start a streak.',
          final n when playedToday => '${plural(n, 'day')} in a row',
          final n => '${plural(n, 'day')} in a row. Play today to keep it.',
        }, style: ArenaType.small.copyWith(color: c.muted)),
      ],
    );
  }
}

/// The next game stands open; the others wait, or show their score.
class _CircuitCourt extends StatelessWidget {
  const _CircuitCourt({
    required this.game,
    required this.day,
    required this.difficulty,
    required this.result,
    required this.open,
    required this.started,
  });

  final GameDefinition game;
  final Day day;
  final Difficulty difficulty;
  final PlayRecord? result;
  final bool open;
  final bool started;

  @override
  Widget build(BuildContext context) {
    final line = game.court.line;
    final tag = 'today-${game.id}';
    final result = this.result;
    final status = result != null
        ? 'done, ${formatNumber(result.score)} points'
        : started
        ? 'in progress'
        : 'not played';
    return Pressable(
      label: '${game.name}, ${game.skill}, $status',
      onTap: () => context.push(GameHost.path(game, day: day, from: tag)),
      child: ConstrainedBox(
        constraints: BoxConstraints(minHeight: open ? 216 : 76),
        child: Stack(
          alignment: Alignment.centerLeft,
          children: [
            Positioned.fill(
              child: Hero(
                tag: tag,
                child: Court(
                  // A finished court trades its markings for the score.
                  style: result == null ? game.court : game.court.bare,
                  inset: open ? 10 : 6,
                ),
              ),
            ),
            if (open)
              Padding(
                padding: const EdgeInsets.all(26),
                child: ConstrainedBox(
                  // Grows with large text.
                  constraints: const BoxConstraints(minHeight: 164),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      CourtPlate(
                        game.court,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              game.name,
                              style: ArenaType.title.copyWith(color: line),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              game.skill,
                              style: ArenaType.small.copyWith(color: line),
                            ),
                          ],
                        ),
                      ),
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 13,
                        ),
                        decoration: ShapeDecoration(
                          color: line,
                          shape: const StadiumBorder(),
                        ),
                        child: Text(
                          started ? 'Continue' : 'Play',
                          style: ArenaType.button.copyWith(
                            color: game.court.line.computeLuminance() > 0.5
                                ? game.court.surround
                                : game.court.paint,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 18,
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: CourtPlate(
                          game.court,
                          child: Text(
                            game.name,
                            style: ArenaType.heading.copyWith(color: line),
                          ),
                        ),
                      ),
                    ),
                    if (result != null)
                      CourtPlate(
                        game.court,
                        child: Row(
                          children: [
                            Balls(
                              ballsFor(
                                won: result.won,
                                performance: result.performance,
                              ),
                              size: 12,
                              empty: line,
                              rim: game.court.ballNeedsRim,
                            ),
                            const SizedBox(width: 12),
                            Text(
                              formatNumber(result.score),
                              style: ArenaType.score(26).copyWith(color: line),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// A compact way into a free-play game.
class GameRow extends StatelessWidget {
  const GameRow({
    super.key,
    required this.game,
    required this.detail,
    required this.from,
  });

  final GameDefinition game;
  final String detail;
  final String from;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final tag = '$from-${game.id}';
    return Pressable(
      onTap: () => context.push(GameHost.path(game, from: tag)),
      child: MergeSemantics(
        child: Row(
          children: [
            SizedBox.square(
              dimension: 72,
              child: Hero(
                tag: tag,
                child: Court(style: game.court, inset: 5),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(game.name, style: ArenaType.heading),
                  const SizedBox(height: 2),
                  Text(detail, style: ArenaType.body.copyWith(color: c.muted)),
                ],
              ),
            ),
            Icon(Icons.chevron_right_rounded, color: c.muted),
          ],
        ),
      ),
    );
  }
}
