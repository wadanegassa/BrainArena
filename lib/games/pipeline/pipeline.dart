import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/cell_grid.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'pipes_engine.dart';

final pipeline = GameDefinition(
  id: 'pipes',
  name: 'Pipeline',
  category: GameCategory.space,
  skill: 'Mental rotation',
  tagline: 'Turn the pipes until all of them fill',
  rules: const [
    'Tap a piece to turn it a quarter. Yellow spreads from the ringed piece '
        'through every pipe that joins up.',
    'Fill the whole board with nothing left dry. Fewer spare turns and less '
        'time score more.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Five by six',
    Difficulty.medium: 'Six by eight',
    Difficulty.hard: 'Seven by ten',
    Difficulty.master: 'Eight by twelve',
  },
  court: CourtPaints.clay(_art),
  resumable: true,
  build: PipesScreen.new,
);

CourtArt _art(double s) {
  Path pipe(List<(double, double)> points) {
    final p = Path()..moveTo(points.first.$1 * s, points.first.$2 * s);
    for (final (x, y) in points.skip(1)) {
      p.lineTo(x * s, y * s);
    }
    return p;
  }

  return CourtArt(
    lines: [
      pipe(const [(0.0, 0.3), (0.34, 0.3), (0.34, 0.62), (0.78, 0.62)]),
      pipe(const [(0.0, 0.42), (0.22, 0.42), (0.22, 0.74), (0.78, 0.74)]),
      pipe(const [(0.5, 0.62), (0.5, 0.18), (1.0, 0.18)]),
      pipe(const [(0.62, 0.62), (0.62, 0.3), (1.0, 0.3)]),
      Path()..addOval(
        Rect.fromCircle(center: Offset(s * 0.83, s * 0.68), radius: s * 0.08),
      ),
    ],
    ball: Offset(s * 0.83, s * 0.68),
  );
}

class PipesScreen extends StatefulWidget {
  const PipesScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<PipesScreen> createState() => _PipesScreenState();
}

class _PipesScreenState extends State<PipesScreen> {
  late final PipesGame _game = switch (widget.run.restored) {
    final state? => PipesGame.fromJson(state),
    null => PipesGame.deal(widget.run.difficulty, widget.run.seed),
  };

  /// Pieces are drawn as they first lay and then rotated, so that a turn is
  /// seen as a turn.
  late final List<int> _drawn = List.of(_game.pipes);
  late final List<int> _turns = List.filled(_game.pipes.length, 0);
  late Set<int> _wet = _game.wet;
  bool _ending = false;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _turn(int i) {
    if (_ending) return;
    _game.turn(i);
    final wet = _game.wet;
    wet.length > _wet.length ? run.feel.bounce() : run.feel.tap();
    setState(() {
      _turns[i]++;
      _wet = wet;
    });
    if (!_game.solved) {
      run.save(_game.toJson());
      return;
    }
    _ending = true;
    final time = run.clock.elapsed;
    run.feel.right();
    _timer = run.clock.schedule(const Duration(milliseconds: 1100), () {
      final performance = _game.performance(time, run.difficulty);
      final base = const [300, 700, 1400, 2200][run.difficulty.index];
      run.finish(
        GameOutcome(
          won: true,
          score: (base * performance).round(),
          performance: performance,
          headline: performance > 0.95 ? 'Not a drop wasted' : 'Flowing freely',
          facts: [
            ('Time', formatClock(time)),
            ('Turns', '${_game.turns}'),
            ('Fewest', '${_game.fewest}'),
          ],
          metrics: {'turns': _game.turns},
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final court = pipeline.court;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Filled', '${_wet.length}/${_game.pipes.length}'),
        Figure('Turns', '${_game.turns}'),
        ClockFigure('Time', run.clock),
      ],
      board: CellGrid(
        court: court,
        columns: _game.columns,
        rows: _game.rows,
        onTap: _turn,
        label: (i) {
          final open = [
            for (final (d, name) in const [
              'up', 'right', 'down', 'left', //
            ].indexed)
              if (_game.pipes[i] & 1 << d != 0) name,
          ];
          return '${placeOf(i, _game.columns)}, ${open.join(' and ')}, '
              '${_wet.contains(i) ? 'filled' : 'dry'}';
        },
        cell: (i, side) => Container(
          margin: const EdgeInsets.all(0.75),
          color: court.paint,
          child: AnimatedRotation(
            turns: _turns[i] / 4,
            duration: context.motion(140),
            curve: Curves.easeOut,
            child: CustomPaint(
              painter: _PipePainter(
                _drawn[i],
                _wet.contains(i) ? c.ball : const Color(0xFFF0C4B4),
                tap: i == _game.source,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PipePainter extends CustomPainter {
  _PipePainter(this.pipe, this.color, {required this.tap});
  final int pipe;
  final Color color;
  final bool tap;

  @override
  void paint(Canvas canvas, Size size) {
    final c = size.center(Offset.zero);
    final w = size.width * 0.24;
    final paint = Paint()
      ..color = color
      ..strokeWidth = w
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    final ends = [
      for (final (d, o) in [
        Offset(c.dx, 0),
        Offset(size.width, c.dy),
        Offset(c.dx, size.height),
        Offset(0, c.dy),
      ].indexed)
        if (pipe & 1 << d != 0) o,
    ];
    for (final e in ends) {
      canvas.drawLine(c, e, paint);
    }
    final dot = Paint()..color = color;
    // A dead end gets a bulb, a joint a rounded corner.
    canvas.drawCircle(c, ends.length == 1 ? w * 1.05 : w / 2, dot);
    if (tap) {
      canvas
        ..drawCircle(c, w * 1.35, dot)
        ..drawCircle(
          c,
          w * 0.95,
          Paint()
            ..color = const Color(0xFF13201F)
            ..style = PaintingStyle.stroke
            ..strokeWidth = w * 0.4,
        );
    }
  }

  @override
  bool shouldRepaint(_PipePainter old) =>
      old.pipe != pipe || old.color != color || old.tap != tap;
}
