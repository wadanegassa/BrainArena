import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/cell_grid.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'sums_engine.dart';

final crossSums = GameDefinition(
  id: 'sums',
  name: 'Cross Sums',
  category: GameCategory.numbers,
  skill: 'Arithmetic logic',
  tagline: 'Strike out numbers until it all adds up',
  rules: const [
    'Each row and column must add up to the total at its end. Tap a number '
        'to strike it out, again to circle it as a keeper, and again to '
        'clear it.',
    'There is exactly one answer. A total fades once its line adds up, but '
        'that alone does not prove the line is right.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Four by four',
    Difficulty.medium: 'Five by five',
    Difficulty.hard: 'Six by six',
    Difficulty.master: 'Seven by seven',
  },
  court: CourtPaints.track(_art),
  resumable: true,
  build: SumsScreen.new,
);

CourtArt _art(double s) {
  final t = s * 0.18;
  Offset at(double x, double y) => Offset(s * 0.12 + t * x, s * 0.12 + t * y);
  return CourtArt(
    lines: [
      for (var i = 0; i <= 3; i++) ...[
        Path()
          ..moveTo(at(0, i * 1.0).dx, at(0, i * 1.0).dy)
          ..lineTo(at(3, i * 1.0).dx, at(3, i * 1.0).dy),
        Path()
          ..moveTo(at(i * 1.0, 0).dx, at(i * 1.0, 0).dy)
          ..lineTo(at(i * 1.0, 3).dx, at(i * 1.0, 3).dy),
      ],
      for (final (x, y) in const [(0, 1), (2, 0), (1, 2)])
        Path()
          ..moveTo(at(x + 0.2, y + 0.8).dx, at(x + 0.2, y + 0.8).dy)
          ..lineTo(at(x + 0.8, y + 0.2).dx, at(x + 0.8, y + 0.2).dy),
      // The totals.
      for (var i = 0; i < 3; i++) ...[
        Path()
          ..moveTo(at(3.45, i + 0.4).dx, at(0, i + 0.4).dy)
          ..lineTo(at(4.05, i + 0.4).dx, at(0, i + 0.4).dy)
          ..moveTo(at(3.45, i + 0.6).dx, at(0, i + 0.6).dy)
          ..lineTo(at(4.05, i + 0.6).dx, at(0, i + 0.6).dy),
      ],
    ],
    ball: at(1.5, 3.75),
  );
}

SumsPuzzle _generate((Difficulty, int) r) => SumsPuzzle.generate(r.$1, r.$2);

class SumsScreen extends StatefulWidget {
  const SumsScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<SumsScreen> createState() => _SumsScreenState();
}

class _SumsScreenState extends State<SumsScreen> {
  SumsGame? _game;
  bool _ending = false;
  int? _hinted;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    if (run.restored case final state?) {
      _game = SumsGame.fromJson(state);
    } else {
      _deal();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _deal() async {
    final puzzle = await compute(_generate, (run.difficulty, run.seed));
    if (mounted) setState(() => _game = SumsGame(puzzle));
  }

  void _settle() {
    final game = _game!;
    setState(() {});
    if (!game.solved) {
      run.save(game.toJson());
      return;
    }
    _ending = true;
    final time = run.clock.elapsed;
    run.feel.right();
    _timer = run.clock.schedule(const Duration(milliseconds: 1000), () {
      final performance = game.performance(time, run.difficulty);
      final base = const [300, 800, 1500, 2300][run.difficulty.index];
      run.finish(
        GameOutcome(
          won: true,
          score: (base * performance).round(),
          performance: performance,
          headline: game.hints == 0 ? 'It all adds up' : 'Sums settled',
          facts: [('Time', formatClock(time)), ('Hints', '${game.hints}')],
          metrics: {'hints': game.hints},
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Hints', '${game?.hints ?? 0}'),
        ClockFigure('Time', run.clock),
      ],
      board: game == null ? const SettingBoard() : _board(game),
      controls: Row(
        children: [
          GameTool(
            Icons.refresh_rounded,
            'Clear all',
            onTap:
                game == null ||
                    _ending ||
                    game.marks.every((m) => m == SumMark.open)
                ? null
                : () {
                    run.feel.tap();
                    game.marks.fillRange(0, game.marks.length, SumMark.open);
                    _hinted = null;
                    _settle();
                  },
          ),
          GameTool(
            Icons.lightbulb_outline_rounded,
            'Hint',
            onTap: game == null || _ending
                ? null
                : () {
                    run.feel.right();
                    _hinted = game.hint();
                    _settle();
                  },
          ),
        ],
      ),
    );
  }

  Widget _board(SumsGame game) {
    final court = crossSums.court;
    final c = context.arena;
    final n = game.puzzle.side;
    final span = n + 1;

    /// The total at the end of a row or column, or null for a number cell.
    ({int target, int now, String name})? total(int i) {
      final (x, y) = (i % span, i ~/ span);
      if (x == n && y == n) return (target: 0, now: 0, name: '');
      if (x == n) {
        return (
          target: game.puzzle.rows[y],
          now: game.rowTotal(y),
          name: 'Row ${y + 1}',
        );
      }
      if (y == n) {
        return (
          target: game.puzzle.columns[x],
          now: game.columnTotal(x),
          name: 'Column ${x + 1}',
        );
      }
      return null;
    }

    int cellAt(int i) => i ~/ span * n + i % span;

    return CellGrid(
      court: court,
      columns: span,
      rows: span,
      isButton: (i) => total(i) == null,
      onTap: (i) {
        if (_ending || total(i) != null) return;
        run.feel.tap();
        game.cycle(cellAt(i));
        _hinted = null;
        _settle();
      },
      label: (i) {
        if (total(i) case final t?) {
          return t.name.isEmpty
              ? ''
              : '${t.name} must be ${t.target}, now ${t.now}';
        }
        final cell = cellAt(i);
        return '${game.puzzle.numbers[cell]}, ${placeOf(i, span)}'
            '${switch (game.marks[cell]) {
              SumMark.open => '',
              SumMark.struck => ', struck out',
              SumMark.kept => ', kept',
            }}';
      },
      cell: (i, side) {
        if (total(i) case final t?) {
          if (t.name.isEmpty) return const SizedBox.shrink();
          final met = t.now == t.target;
          return Center(
            child: Text(
              '${t.target}',
              textScaler: TextScaler.noScaling,
              style: ArenaType.score(
                side * 0.5,
              ).copyWith(color: court.line.withValues(alpha: met ? 0.45 : 1)),
            ),
          );
        }
        final cell = cellAt(i);
        final mark = game.marks[cell];
        final struck = mark == SumMark.struck;
        return AnimatedContainer(
          duration: context.motion(140),
          margin: const EdgeInsets.all(1.5),
          decoration: BoxDecoration(
            color: struck ? court.paint : c.surface,
            borderRadius: BorderRadius.circular(3),
            border: _hinted == cell
                ? Border.all(color: c.ball, width: 3)
                : null,
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (mark == SumMark.kept)
                Container(
                  width: side * 0.74,
                  height: side * 0.74,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: court.accent(Theme.of(context).brightness),
                      width: 2.5,
                    ),
                  ),
                ),
              Text(
                '${game.puzzle.numbers[cell]}',
                textScaler: TextScaler.noScaling,
                style: ArenaType.digit(side * 0.46, weight: 680).copyWith(
                  color: struck ? court.line.withValues(alpha: 0.6) : c.ink,
                  decoration: struck ? TextDecoration.lineThrough : null,
                  decorationColor: court.line,
                  decorationThickness: 2,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
