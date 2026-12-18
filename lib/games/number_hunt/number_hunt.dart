import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/cell_grid.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'hunt_engine.dart';

final numberHunt = GameDefinition(
  id: 'hunt',
  name: 'Number Hunt',
  category: GameCategory.focus,
  skill: 'Visual search',
  tagline: 'Find every number, in order, fast',
  rules: const [
    'The numbers are scattered over the court. Tap 1, then 2, then 3, until '
        'you have found them all.',
    'Beat the clock to win. The faster you finish, the more it is worth, and '
        'wrong taps take a little off.',
  ],
  difficultyNotes: const {
    Difficulty.easy: '1 to 16 in 40 seconds',
    Difficulty.medium: '1 to 25 in 70 seconds',
    Difficulty.hard: '1 to 36 in two minutes',
    Difficulty.master: '1 to 25, and they move after every tap',
  },
  court: CourtPaints.squash(_art),
  build: HuntScreen.new,
);

CourtArt _art(double s) {
  const spots = [
    (0.2, 0.3), (0.52, 0.2), (0.36, 0.55), (0.78, 0.42), (0.6, 0.76), //
  ];
  Offset at(int i) => Offset(spots[i].$1 * s, spots[i].$2 * s);
  return CourtArt(
    lines: [
      for (var i = 0; i < 4; i++)
        Path()..addOval(Rect.fromCircle(center: at(i), radius: s * 0.07)),
      for (var i = 0; i < 4; i++)
        () {
          final way = at(i + 1) - at(i);
          final unit = way / way.distance * s * 0.09;
          final (from, to) = (at(i) + unit, at(i + 1) - unit);
          return Path()
            ..moveTo(from.dx, from.dy)
            ..lineTo(to.dx, to.dy);
        }(),
    ],
    ball: at(4),
  );
}

class HuntScreen extends StatefulWidget {
  const HuntScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<HuntScreen> createState() => _HuntScreenState();
}

class _HuntScreenState extends State<HuntScreen> {
  late final HuntGame _game = HuntGame(widget.run.difficulty, widget.run.seed);
  late final ClockTimer _bell;
  int? _slip;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    _bell = run.clock.schedule(_game.limit, () => _finish(_game.limit));
  }

  @override
  void dispose() {
    _bell.cancel();
    _timer?.cancel();
    super.dispose();
  }

  void _touch(int cell) {
    if (_game.done) return;
    final right = _game.touch(cell);
    if (right == null) return;
    _timer?.cancel();
    if (right) {
      run.feel.tap();
      setState(() => _slip = null);
      if (_game.done) {
        _bell.cancel();
        final time = run.clock.elapsed;
        run.feel.right();
        _timer = run.clock.schedule(
          const Duration(milliseconds: 600),
          () => _finish(time),
        );
      }
      return;
    }
    run.feel.wrong();
    setState(() => _slip = cell);
    _timer = run.clock.schedule(
      const Duration(milliseconds: 350),
      () => setState(() => _slip = null),
    );
  }

  void _finish(Duration time) {
    final performance = _game.performance(time);
    run.finish(
      GameOutcome(
        won: _game.done,
        score: _game.score(time),
        performance: performance,
        headline: !_game.done
            ? 'Out of time'
            : performance > 0.95
            ? 'Eagle-eyed'
            : 'All found',
        facts: [
          ('Found', '${_game.next - 1} of ${_game.numbers.length}'),
          ('Time', formatClock(time)),
          ('Wrong taps', '${_game.wrong}'),
        ],
        metrics: {
          if (_game.done) 'seconds': time.inSeconds,
          'wrong': _game.wrong,
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final court = numberHunt.court;
    final c = context.arena;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Find', '${min(_game.next, _game.numbers.length)}'),
        ClockFigure('Time', run.clock, countdown: _game.limit),
      ],
      prompt: TimeLine(
        clock: run.clock,
        from: Duration.zero,
        length: _game.limit,
        color: court.accent(Theme.of(context).brightness),
        active: !_game.done,
      ),
      board: CellGrid(
        court: court,
        columns: _game.side,
        rows: _game.side,
        instant: true,
        onTap: _touch,
        label: (i) => '${_game.numbers[i]}${_game.isFound(i) ? ', found' : ''}',
        cell: (i, side) {
          final found = _game.isFound(i);
          return AnimatedContainer(
            duration: context.motion(120),
            margin: const EdgeInsets.all(2),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: _slip == i
                  ? const Color(0xFF13201F)
                  : found
                  ? court.paint
                  : c.surface,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Text(
              '${_game.numbers[i]}',
              textScaler: TextScaler.noScaling,
              style: ArenaType.digit(side * 0.42, weight: 700).copyWith(
                color: _slip == i
                    ? Colors.white
                    : found
                    ? court.line.withValues(alpha: 0.45)
                    : c.ink,
              ),
            ),
          );
        },
      ),
    );
  }
}
