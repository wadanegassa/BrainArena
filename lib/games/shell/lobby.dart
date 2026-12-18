import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/progress_repository.dart';
import '../../data/providers.dart';
import '../../progress/daily.dart';
import '../../progress/play_record.dart';
import '../game_definition.dart';

class Lobby extends ConsumerStatefulWidget {
  const Lobby({
    super.key,
    required this.game,
    required this.day,
    required this.heroTag,
    required this.onPlay,
    required this.onLeave,
  });

  final GameDefinition game;
  final Day? day;
  final String? heroTag;
  final void Function(Difficulty difficulty, {SavedRun? saved}) onPlay;
  final VoidCallback onLeave;

  @override
  ConsumerState<Lobby> createState() => _LobbyState();
}

class _LobbyState extends ConsumerState<Lobby> {
  Difficulty? _picked;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final game = widget.game;
    final progress = ref.watch(progressProvider);
    final stats = progress.statsFor(game.id);

    final saved = ref
        .watch(savesProvider)
        .value
        ?.where((s) => s.gameId == game.id && s.dailyDay == widget.day)
        .firstOrNull;

    final difficulty = switch (widget.day) {
      final day? => DailyCircuit.forDay(day, [game.id]).difficulty,
      null => _picked ?? stats.recent.lastOrNull?.difficulty ?? Difficulty.easy,
    };
    final locked = !progress.isUnlocked(game.id, difficulty);
    final best = stats.best[difficulty];

    final court = AspectRatio(
      aspectRatio: 1.25,
      child: FreshCourt(style: game.court, duration: context.motion(900)),
    );

    final wide = isWide(context);
    final picture = ExcludeSemantics(
      child: widget.heroTag == null
          ? court
          : Hero(tag: widget.heroTag!, child: court),
    );

    final top = Row(
      children: [
        Transform.translate(
          offset: const Offset(-12, 0),
          child: RoundIconButton(
            Icons.arrow_back_rounded,
            label: 'Back',
            onTap: widget.onLeave,
          ),
        ),
        const Spacer(),
        if (widget.day != null)
          Text(
            "Today's circuit, ${difficulty.label}",
            style: ArenaType.small.copyWith(color: c.muted),
          ),
      ],
    );

    final details = Column(
      children: [
        Expanded(
          child: SoftEnd(
            child: ListView(
              shrinkWrap: wide,
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              children: [
                if (!wide) ...[
                  top,
                  const SizedBox(height: 4),
                  picture,
                  const SizedBox(height: 20),
                ],
                Semantics(
                  header: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(game.name, style: ArenaType.display),
                  ),
                ),
                if (best != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    '${difficulty.label} best ${formatNumber(best)}',
                    style: ArenaType.bodyStrong,
                  ),
                ],
                if (stats.plays > 0)
                  Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      '${plural(stats.plays, 'game')} played, '
                      '${stats.wins} won, rating ${stats.rating}',
                      style: ArenaType.small.copyWith(color: c.muted),
                    ),
                  ),
                const SizedBox(height: 12),
                for (final rule in game.rules)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                      rule,
                      style: ArenaType.body.copyWith(color: c.muted),
                    ),
                  ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  locked
                      ? 'Win a Hard game to open Master.'
                      : game.difficultyNotes[difficulty]!,
                  textAlign: TextAlign.center,
                  style: ArenaType.small.copyWith(color: c.ink),
                ),
              ),
              if (widget.day == null) ...[
                Segments(
                  options: {for (final d in Difficulty.values) d: d.label},
                  value: difficulty,
                  locked: {
                    if (!progress.isUnlocked(game.id, Difficulty.master))
                      Difficulty.master,
                  },
                  onChanged: (d) => setState(() => _picked = d),
                ),
                const SizedBox(height: 12),
              ],
              if (saved != null) ...[
                ArenaButton(
                  'Continue ${saved.difficulty.label}, '
                  '${formatClock(saved.elapsed)}',
                  onTap: () => widget.onPlay(saved.difficulty, saved: saved),
                ),
                const SizedBox(height: 10),
              ],
              if (saved == null || widget.day == null)
                ArenaButton(
                  saved == null ? 'Play' : 'New game',
                  quiet: saved != null,
                  onTap: locked ? null : () => widget.onPlay(difficulty),
                ),
            ],
          ),
        ),
      ],
    );

    return SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: wide ? 1040 : 560),
          child: wide
              ? Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
                  child: Column(
                    children: [
                      top,
                      Expanded(
                        child: Row(
                          children: [
                            Expanded(flex: 6, child: Center(child: picture)),
                            const SizedBox(width: 36),
                            Expanded(flex: 5, child: details),
                          ],
                        ),
                      ),
                    ],
                  ),
                )
              : details,
        ),
      ),
    );
  }
}
