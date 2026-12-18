import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/cell_grid.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'picture_engine.dart';

final pictureCross = GameDefinition(
  id: 'picture',
  name: 'Picture Cross',
  category: GameCategory.logic,
  skill: 'Deduction',
  tagline: 'Fill the squares the numbers describe',
  rules: const [
    'The numbers beside each line are its runs of filled squares, in order, '
        'with at least one gap between runs. Tap or drag to fill, and switch '
        'to Cross to rule squares out.',
    'Every picture can be reasoned out. Filling a wrong square costs a life, '
        'and you have three.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Five by five',
    Difficulty.medium: 'Seven by seven',
    Difficulty.hard: 'Nine by nine',
    Difficulty.master: 'Eleven by eleven',
  },
  court: CourtPaints.hard(_art),
  resumable: true,
  build: PictureScreen.new,
);

CourtArt _art(double s) {
  final t = s * 0.13;
  final o = s * 0.24;
  Rect tile(int x, int y) => Rect.fromLTWH(o + t * x, o + t * y, t, t);
  const on = {
    (1, 0), (3, 0), (0, 1), (1, 1), (2, 1), (3, 1), (4, 1), //
    (1, 2), (2, 2), (3, 2), (2, 3),
  };
  return CourtArt(
    lines: [
      Path()..addRect(Rect.fromLTWH(o, o, t * 5, t * 5)),
      // The clues, as dashes.
      for (var i = 0; i < 5; i++) ...[
        Path()
          ..moveTo(s * 0.14, o + t * (i + 0.5))
          ..lineTo(s * 0.19, o + t * (i + 0.5)),
        Path()
          ..moveTo(o + t * (i + 0.5), s * 0.14)
          ..lineTo(o + t * (i + 0.5), s * 0.19),
      ],
    ],
    fills: [
      for (final (x, y) in on) Path()..addRect(tile(x, y).deflate(s * 0.012)),
    ],
    ball: tile(2, 4).center,
  );
}

Picture _generate((Difficulty, int) r) => Picture.generate(r.$1, r.$2);

class PictureScreen extends StatefulWidget {
  const PictureScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<PictureScreen> createState() => _PictureScreenState();
}

class _PictureScreenState extends State<PictureScreen> {
  PictureGame? _game;
  bool _crossing = false;
  bool _ending = false;
  int? _hinted;

  /// What this drag does, and the line it keeps to.
  bool _dragCrosses = true;
  int _from = 0;
  bool? _alongRow;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    if (run.restored case final state?) {
      _game = PictureGame.fromJson(state);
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
    final picture = await compute(_generate, (run.difficulty, run.seed));
    if (mounted) setState(() => _game = PictureGame(picture));
  }

  void _tap(int cell) {
    final game = _game!;
    if (_ending) return;
    if (_crossing) {
      if (game.marks[cell] == true) return;
      game.cross(cell, on: game.marks[cell] == null);
      run.feel.tap();
    } else {
      // A cross is there to protect the square.
      if (game.marks[cell] != null) return;
      game.fill(cell) ? run.feel.tap() : run.feel.wrong();
    }
    _settle();
  }

  void _drag(int cell, {required bool first}) {
    final game = _game!;
    if (_ending) return;
    final side = game.picture.side;
    if (first) {
      _from = cell;
      _alongRow = null;
      _dragCrosses = game.marks[cell] != false;
    } else {
      // Keep to one line, so a wandering finger does no harm.
      _alongRow ??= cell ~/ side == _from ~/ side;
      cell = _alongRow!
          ? _from ~/ side * side + cell % side
          : cell ~/ side * side + _from % side;
    }
    if (_crossing) {
      if (game.marks[cell] == true) return;
      game.cross(cell, on: _dragCrosses);
      run.feel.tap();
      _settle();
    } else {
      _tap(cell);
    }
  }

  void _settle() {
    final game = _game!;
    setState(() => _hinted = null);
    _check(game);
  }

  void _check(PictureGame game) {
    if (!game.solved && !game.lost) {
      run.save(game.toJson());
      return;
    }
    _ending = true;
    final time = run.clock.elapsed;
    if (game.solved) run.feel.right();
    _timer = run.clock.schedule(
      const Duration(milliseconds: 1300),
      () => _finish(time),
    );
  }

  void _finish(Duration time) {
    final game = _game!;
    final performance = game.performance(time, run.difficulty);
    final base = const [300, 800, 1600, 2500][run.difficulty.index];
    run.finish(
      GameOutcome(
        won: game.solved,
        score: (base * performance).round(),
        performance: performance,
        headline: !game.solved
            ? 'Out of lives'
            : game.misses == 0
            ? 'Picture perfect'
            : 'Picture complete',
        facts: [
          ('Time', formatClock(time)),
          ('Wrong fills', '${game.misses}'),
          ('Hints', '${game.hints}'),
        ],
        metrics: {'misses': game.misses, 'hints': game.hints},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    return GameScaffold(
      run: run,
      scoreboard: [
        Lives(left: PictureGame.lives - (game?.misses ?? 0)),
        ClockFigure('Time', run.clock),
      ],
      board: game == null ? const SettingBoard() : _board(game),
      controls: Row(
        children: [
          GameTool(
            Icons.square_rounded,
            'Fill',
            on: !_crossing,
            onTap: () => setState(() => _crossing = false),
          ),
          GameTool(
            Icons.close_rounded,
            'Cross',
            on: _crossing,
            onTap: () => setState(() => _crossing = true),
          ),
          GameTool(
            Icons.lightbulb_outline_rounded,
            'Hint',
            onTap: game == null || _ending
                ? null
                : () {
                    run.feel.right();
                    setState(() => _hinted = game.hint());
                    _check(game);
                  },
          ),
        ],
      ),
    );
  }

  Widget _board(PictureGame game) {
    final picture = game.picture;
    final side = picture.side;
    int deepest(List<List<int>> clues) =>
        clues.fold(0, (d, c) => c.length > d ? c.length : d);
    final across = deepest(picture.rows);
    final down = deepest(picture.columns);

    return LayoutBuilder(
      builder: (context, box) {
        const pad = 4.0;
        // A clue figure takes about two thirds of a cell.
        final byWidth = (box.maxWidth - pad * 2) / (side + across * 0.62 + 0.3);
        final byHeight = (box.maxHeight - pad * 2) / (side + down * 0.72 + 0.3);
        final t = [byWidth, byHeight, 64.0].reduce((a, b) => a < b ? a : b);
        final figure = (t * 0.56).clamp(0.0, 24.0);
        final left = t * (across * 0.62 + 0.3);
        final top = t * (down * 0.72 + 0.3);

        Widget clue(List<int> runs, bool done, Axis axis) {
          final style = ArenaType.digit(figure, weight: 720).copyWith(
            color: context.arena.ink.withValues(alpha: done ? 0.35 : 1),
          );
          return Semantics(
            label: runs.join(' '),
            excludeSemantics: true,
            child: Flex(
              direction: axis,
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                for (final n in runs)
                  SizedBox(
                    width: axis == Axis.horizontal ? t * 0.62 : null,
                    height: axis == Axis.vertical ? t * 0.72 : null,
                    child: Center(
                      child: Text(
                        '$n',
                        textScaler: TextScaler.noScaling,
                        style: style,
                      ),
                    ),
                  ),
                SizedBox.square(dimension: t * 0.15),
              ],
            ),
          );
        }

        bool done(Iterable<int> cells) =>
            cells.every((i) => !picture.cells[i] || game.marks[i] == true);

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: EdgeInsets.only(left: left + pad, right: pad),
              child: SizedBox(
                height: top,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var x = 0; x < side; x++)
                      SizedBox(
                        width: t,
                        child: clue(
                          picture.columns[x],
                          done([for (var y = 0; y < side; y++) y * side + x]),
                          Axis.vertical,
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: left,
                  child: Padding(
                    padding: const EdgeInsets.only(top: pad),
                    child: Column(
                      children: [
                        for (var y = 0; y < side; y++)
                          SizedBox(
                            height: t,
                            child: clue(
                              picture.rows[y],
                              done([
                                for (var x = 0; x < side; x++) y * side + x,
                              ]),
                              Axis.horizontal,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(
                  width: t * side + pad * 2,
                  height: t * side + pad * 2,
                  child: CellGrid(
                    court: pictureCross.court,
                    columns: side,
                    rows: side,
                    padding: pad,
                    onTap: _tap,
                    onDrag: _drag,
                    label: (i) =>
                        '${placeOf(i, side)}, ${switch (game.marks[i]) {
                          true => 'filled',
                          false => 'crossed',
                          null => 'open',
                        }}',
                    cell: (i, t) => _cell(game, i, t),
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  Widget _cell(PictureGame game, int i, double t) {
    final c = context.arena;
    final side = game.picture.side;
    final court = pictureCross.court;
    final mark = game.marks[i];
    // Every fifth line is heavier, which makes counting easier.
    final (x, y) = (i % side, i ~/ side);
    return Container(
      margin: EdgeInsets.only(
        left: x % 5 == 0 && x > 0 ? 2 : 0.5,
        top: y % 5 == 0 && y > 0 ? 2 : 0.5,
        right: 0.5,
        bottom: 0.5,
      ),
      color: mark == true ? null : c.surface,
      child: mark == true
          ? TweenAnimationBuilder(
              tween: Tween(begin: 0.6, end: 1.0),
              duration: context.motion(140),
              builder: (_, v, child) => Transform.scale(scale: v, child: child),
              child: ColoredBox(
                color: i == _hinted || _ending && game.solved
                    ? c.ball
                    : court.paint,
              ),
            )
          : mark == false && !(_ending && game.solved)
          ? Icon(Icons.close_rounded, size: t * 0.62, color: c.muted)
          : null,
    );
  }
}
