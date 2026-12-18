import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'mines_engine.dart';

final minesweeper = GameDefinition(
  id: 'mines',
  name: 'Minesweeper',
  category: GameCategory.logic,
  skill: 'Deduction',
  tagline: 'A minefield you never have to guess in',
  rules: const [
    'A number counts the mines touching its square. Tap to open a square, '
        'hold to flag one. Tap a number once its mines are flagged to open '
        'the rest around it.',
    'Every field can be cleared by reasoning alone. You can survive two '
        'mines, but not a third.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Eight by ten, 10 mines',
    Difficulty.medium: 'Nine by twelve, 18 mines',
    Difficulty.hard: 'Nine by fifteen, 27 mines',
    Difficulty.master: 'Nine by sixteen, 32 mines',
  },
  court: CourtPaints.hard(_art),
  resumable: true,
  build: MinesScreen.new,
);

CourtArt _art(double s) {
  final m = s * 0.14;
  final t = (s - m * 2) / 5;
  Rect tile(int x, int y) => Rect.fromLTWH(m + t * x, m + t * y, t, t);
  const open = {(1, 2), (2, 2), (1, 3), (2, 3), (3, 3), (2, 1)};
  return CourtArt(
    lines: [
      Path()..addRect(Rect.fromLTWH(m, m, t * 5, t * 5)),
      for (var i = 1; i < 5; i++) ...[
        Path()
          ..moveTo(m + t * i, m)
          ..lineTo(m + t * i, m + t * 5),
        Path()
          ..moveTo(m, m + t * i)
          ..lineTo(m + t * 5, m + t * i),
      ],
    ],
    fills: [
      for (final (x, y) in open) Path()..addRect(tile(x, y).deflate(s * 0.02)),
    ],
    ball: tile(3, 1).center,
  );
}

MineField _generate((Difficulty, int) request) =>
    MineField.generate(request.$1, request.$2);

class MinesScreen extends StatefulWidget {
  const MinesScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<MinesScreen> createState() => _MinesScreenState();
}

class _MinesScreenState extends State<MinesScreen> {
  MinesGame? _game;
  bool _flagging = false;
  MineProof? _hint;
  bool _ending = false;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    if (run.restored case final state?) {
      _game = MinesGame.fromJson(state);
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
    final field = await compute(_generate, (run.difficulty, run.seed));
    if (mounted) setState(() => _game = MinesGame(field));
  }

  void _tap(int cell) =>
      _flagging && !_game!.open.contains(cell) ? _flag(cell) : _dig(cell);

  void _hold(int cell) => _flagging ? _dig(cell) : _flag(cell);

  void _dig(int cell) {
    if (_ending) return;
    final result = _game!.dig(cell);
    switch (result) {
      case Dig.ignored:
        return;
      case Dig.opened || Dig.cleared:
        run.feel.tap();
      case Dig.mine:
        run.feel.wrong();
    }
    _settle();
  }

  void _flag(int cell) {
    if (_ending || !_game!.toggleFlag(cell)) return;
    run.feel.bounce();
    _settle();
  }

  void _settle() {
    final game = _game!;
    setState(() => _hint = null);
    if (!game.cleared && !game.lost) {
      run.save(game.toJson());
      return;
    }
    _ending = true;
    final time = run.clock.elapsed;
    // A moment to see how it ended.
    _timer = run.clock.schedule(
      Duration(milliseconds: game.lost ? 1800 : 700),
      () => _finish(time),
    );
  }

  void _finish(Duration time) {
    final game = _game!;
    final performance = game.performance(time, run.difficulty);
    final base = const [400, 900, 1600, 2400][run.difficulty.index];
    run.finish(
      GameOutcome(
        won: game.cleared,
        score: (base * performance).round(),
        performance: performance,
        headline: !game.cleared
            ? 'Third mine'
            : game.hit.isEmpty
            ? 'Not a scratch'
            : 'Field cleared',
        facts: [
          ('Time', formatClock(time)),
          ('Mines hit', '${game.hit.length}'),
          ('Hints', '${game.hints}'),
        ],
        metrics: {'hit': game.hit.length, 'hints': game.hints},
      ),
    );
  }

  void _askHint() {
    final proof = _game!.hint();
    if (proof == null) return;
    run.feel.tap();
    setState(() {
      _game!.hints++;
      _hint = proof;
    });
    run.save(_game!.toJson());
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Mines', '${max(0, game?.minesLeft ?? 0)}'),
        Lives(left: MinesGame.lives - (game?.hit.length ?? 0)),
        ClockFigure('Time', run.clock),
      ],
      board: game == null
          ? const SettingBoard()
          : AspectRatio(
              aspectRatio: game.field.columns / game.field.rows,
              child: _Field(
                game: game,
                hint: _hint,
                revealed: game.lost,
                onTap: _tap,
                onHold: _hold,
              ),
            ),
      controls: AnimatedSize(
        duration: context.motion(180),
        alignment: Alignment.bottomCenter,
        child: switch (_hint) {
          final hint? => HintPanel(
            text: hint.text,
            action: hint.safe.isEmpty ? 'Flag it' : 'Open it',
            onDismiss: () => setState(() => _hint = null),
            onTake: () {
              run.feel.right();
              game!.take(hint);
              _settle();
            },
          ),
          null => Row(
            children: [
              GameTool(
                Icons.touch_app_outlined,
                'Open',
                on: !_flagging,
                onTap: game == null
                    ? null
                    : () => setState(() => _flagging = false),
              ),
              GameTool(
                Icons.flag_outlined,
                'Flag',
                on: _flagging,
                onTap: game == null
                    ? null
                    : () => setState(() => _flagging = true),
              ),
              GameTool(
                Icons.lightbulb_outline_rounded,
                'Hint',
                onTap: game == null || _ending ? null : _askHint,
              ),
            ],
          ),
        },
      ),
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({
    required this.game,
    required this.hint,
    required this.revealed,
    required this.onTap,
    required this.onHold,
  });

  final MinesGame game;
  final MineProof? hint;

  /// Shows every mine, once the game is lost.
  final bool revealed;
  final ValueChanged<int> onTap;
  final ValueChanged<int> onHold;

  @override
  Widget build(BuildContext context) {
    final field = game.field;
    final court = minesweeper.court;
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: court.surround,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Column(
        children: [
          for (var y = 0; y < field.rows; y++)
            Expanded(
              child: Row(
                children: [
                  for (var x = 0; x < field.columns; x++)
                    Expanded(child: _cell(context, y * field.columns + x)),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _cell(BuildContext context, int cell) {
    final c = context.arena;
    final court = minesweeper.court;
    final dark = Theme.of(context).brightness;
    final open = game.open.contains(cell);
    final hit = game.hit.contains(cell);
    final flag = game.flags.contains(cell);
    final count = game.field.counts[cell];
    final mine = revealed && game.field.mines.contains(cell);
    final target =
        hint != null &&
        (hint!.safe.contains(cell) || hint!.mines.contains(cell));
    final source = hint?.because.contains(cell) ?? false;

    final state = hit
        ? 'mine'
        : flag
        ? 'flagged'
        : !open
        ? 'covered'
        : count == 0
        ? 'clear'
        : '$count';
    return Semantics(
      button: !open,
      excludeSemantics: true,
      label:
          'Row ${cell ~/ game.field.columns + 1}, '
          'column ${cell % game.field.columns + 1}, $state',
      onTap: () => onTap(cell),
      onLongPress: () => onHold(cell),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(cell),
        onLongPress: () => onHold(cell),
        child: Container(
          margin: const EdgeInsets.all(1),
          decoration: BoxDecoration(
            color: source
                ? Color.alphaBlend(c.ball.withValues(alpha: 0.45), c.surface)
                : open
                ? c.surface
                : hit
                ? const Color(0xFFB3261E)
                : court.paint,
            borderRadius: BorderRadius.circular(2),
            border: target
                ? Border.all(color: c.ball, width: 3)
                : open || hit
                ? null
                : Border.all(color: court.line.withValues(alpha: 0.28)),
          ),
          child: LayoutBuilder(
            builder: (_, box) {
              final side = box.biggest.shortestSide;
              if (hit || mine && !flag) {
                return Icon(
                  Icons.close_rounded,
                  size: side * 0.8,
                  color: Colors.white,
                );
              }
              // A flag is a ball resting on the square.
              if (flag) {
                return Center(
                  child: Container(
                    width: side * 0.5,
                    height: side * 0.5,
                    decoration: BoxDecoration(
                      color: c.ball,
                      shape: BoxShape.circle,
                    ),
                  ),
                );
              }
              if (!open || count == 0) return const SizedBox.expand();
              return Center(
                child: Text(
                  '$count',
                  textScaler: TextScaler.noScaling,
                  style: ArenaType.digit(side * 0.62, weight: 740).copyWith(
                    color: switch (count) {
                      1 => court.accent(dark),
                      2 => c.good,
                      3 => c.danger,
                      _ => c.ink,
                    },
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
