import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'boxes_engine.dart';

final dotsAndBoxes = GameDefinition(
  id: 'boxes',
  name: 'Dots and Boxes',
  category: GameCategory.strategy,
  skill: 'Planning',
  tagline: 'Draw the line that closes the box',
  rules: const [
    'Take turns drawing a line between two dots. Whoever draws the fourth '
        'side of a box owns it, and must draw again.',
    'The most boxes wins. Try not to draw the third side of a box, because '
        'that hands it over.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Nine boxes, a careless opponent',
    Difficulty.medium: 'Fifteen boxes, an opponent who never misses one',
    Difficulty.hard: '25 boxes, an opponent who gives little away',
    Difficulty.master: '25 boxes, and a perfect endgame',
  },
  court: CourtPaints.grass(_art),
  resumable: true,
  build: BoxesScreen.new,
);

CourtArt _art(double s) {
  Offset at(int x, int y) => Offset(s * (0.2 + x * 0.2), s * (0.2 + y * 0.2));
  Path line(int x, int y, int x2, int y2) => Path()
    ..moveTo(at(x, y).dx, at(x, y).dy)
    ..lineTo(at(x2, y2).dx, at(x2, y2).dy);
  return CourtArt(
    lines: [
      line(0, 0, 2, 0),
      line(1, 0, 1, 2),
      line(0, 2, 1, 2),
      line(1, 1, 2, 1),
      line(2, 0, 2, 1),
      line(2, 2, 3, 2),
      line(3, 1, 3, 3),
      line(0, 2, 0, 3),
    ],
    fills: [
      for (var y = 0; y < 4; y++)
        for (var x = 0; x < 4; x++)
          Path()..addOval(Rect.fromCircle(center: at(x, y), radius: s * 0.022)),
    ],
    ball: Offset(s * 0.5, s * 0.3),
  );
}

class BoxesScreen extends StatefulWidget {
  const BoxesScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<BoxesScreen> createState() => _BoxesScreenState();
}

class _BoxesScreenState extends State<BoxesScreen> {
  late final BoxesGame _game = BoxesGame(
    widget.run.difficulty,
    (widget.run.restored?['moves'] as List?)?.cast<int>().toList(),
  );
  late BoxBoard _board = _game.board;
  bool _ending = false;
  ClockTimer? _timer;

  GameRun get run => widget.run;
  bool get _yours => !_ending && _board.turn == 1;

  @override
  void initState() {
    super.initState();
    if (!_yours) _reply();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _draw(int line) {
    if (!_yours) return;
    _play(line);
  }

  void _play(int line) {
    final closed = _game.play(line);
    if (closed == null) return;
    closed > 0 ? run.feel.bounce() : run.feel.tap();
    setState(() => _board = _game.board);
    if (_board.isFull) {
      _end();
      return;
    }
    run.save({'moves': _game.moves});
    if (!_yours) _reply();
  }

  Future<void> _reply() async {
    final asked = run.clock.elapsed;
    final line = await compute(boxesReply, (
      _game.columns,
      _game.rows,
      List.of(_game.moves),
      run.difficulty,
      run.seed,
    ));
    if (!mounted) return;
    // Slow enough to see each line of a long chain.
    final left =
        const Duration(milliseconds: 420) - (run.clock.elapsed - asked);
    _timer = run.clock.schedule(
      left.isNegative ? Duration.zero : left,
      () => _play(line),
    );
  }

  void _end() {
    final (mine, theirs) = (_board.count(1), _board.count(-1));
    final won = mine > theirs;
    final performance = BoxesGame.performance(_board);
    setState(() => _ending = true);
    won ? run.feel.right() : run.feel.wrong();
    _timer = run.clock.schedule(
      const Duration(milliseconds: 1400),
      () => run.finish(
        GameOutcome(
          won: won,
          score:
              (const [300, 700, 1400, 2200][run.difficulty.index] * performance)
                  .round(),
          performance: performance,
          headline: won
              ? mine >= theirs * 2
                    ? 'Boxed them in'
                    : 'The most boxes'
              : 'They closed more',
          facts: [('Your boxes', '$mine'), ('Theirs', '$theirs')],
          metrics: {'boxes': mine, 'lead': max(0, mine - theirs)},
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final (mine, theirs) = (_board.count(1), _board.count(-1));
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('You', '$mine'),
        Figure('Them', '$theirs'),
        ClockFigure('Time', run.clock),
      ],
      prompt: GameNote(
        _ending
            ? mine > theirs
                  ? 'You win'
                  : 'They win'
            : _yours
            ? 'Your move'
            : 'Thinking',
      ),
      board: LayoutBuilder(builder: (_, box) => _field(box)),
    );
  }

  Widget _field(BoxConstraints box) {
    final court = dotsAndBoxes.court;
    final (columns, rows) = (_board.columns, _board.rows);
    const edge = 28.0;
    final unit = [
      (box.maxWidth - edge * 2) / columns,
      (box.maxHeight - edge * 2) / rows,
      110.0,
    ].reduce(min);
    final last = _game.moves.lastOrNull;

    Offset dot(int x, int y) => Offset(edge + x * unit, edge + y * unit);
    (Offset, Offset) ends(int line) {
      final (x, y) = _board.startOf(line);
      return (dot(x, y), _board.isAcross(line) ? dot(x + 1, y) : dot(x, y + 1));
    }

    /// The free line closest to a touch.
    int? near(Offset p) {
      int? best;
      var reach = unit * 0.5;
      for (final l in _board.open) {
        final (a, b) = ends(l);
        final d = (p - (a + b) / 2).distance;
        if (d < reach) {
          reach = d;
          best = l;
        }
      }
      return best;
    }

    return Center(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapUp: (d) {
          final line = near(d.localPosition);
          if (line != null) _draw(line);
        },
        child: SizedBox(
          width: columns * unit + edge * 2,
          height: rows * unit + edge * 2,
          child: Stack(
            children: [
              Positioned.fill(
                child: TweenAnimationBuilder(
                  // Only the newest line is drawn out.
                  key: ValueKey(_game.moves.length),
                  tween: Tween(begin: last == null ? 1.0 : 0.0, end: 1.0),
                  duration: context.motion(220),
                  curve: Curves.easeOut,
                  builder: (_, t, _) => CustomPaint(
                    painter: _BoxesPainter(
                      board: _board,
                      court: court,
                      ball: context.arena.ball,
                      last: last,
                      drawn: t,
                      edge: edge,
                      unit: unit,
                    ),
                  ),
                ),
              ),
              for (var l = 0; l < _board.drawn.length; l++)
                Positioned.fromRect(
                  rect: Rect.fromCenter(
                    center: (ends(l).$1 + ends(l).$2) / 2,
                    width: unit * 0.6,
                    height: unit * 0.6,
                  ),
                  child: Semantics(
                    key: ValueKey('line-$l'),
                    button: _board.drawn[l] == 0,
                    label: _name(l),
                    onTap: _board.drawn[l] == 0 && _yours
                        ? () => _draw(l)
                        : null,
                    child: const SizedBox.expand(),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  String _name(int line) {
    final (x, y) = _board.startOf(line);
    final where = _board.isAcross(line)
        ? 'Across, line ${y + 1}, column ${x + 1}'
        : 'Down, line ${x + 1}, row ${y + 1}';
    return '$where, ${switch (_board.drawn[line]) {
      1 => 'yours',
      -1 => 'theirs',
      _ => 'free',
    }}';
  }
}

class _BoxesPainter extends CustomPainter {
  _BoxesPainter({
    required this.board,
    required this.court,
    required this.ball,
    required this.last,
    required this.drawn,
    required this.edge,
    required this.unit,
  });

  final BoxBoard board;
  final CourtStyle court;
  final Color ball;
  final int? last;
  final double drawn;
  final double edge;
  final double unit;

  static const _dark = Color(0xFF13201F);

  @override
  void paint(Canvas canvas, Size size) {
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6)),
        Paint()..color = court.surround,
      )
      ..drawRect((Offset.zero & size).deflate(8), Paint()..color = court.paint);
    Offset dot(int x, int y) => Offset(edge + x * unit, edge + y * unit);

    final fresh = last == null ? const <int>[] : board.boxesBy(last!);
    for (final (b, owner) in board.owner.indexed) {
      if (owner == 0) continue;
      final at = dot(b % board.columns, b ~/ board.columns);
      final grown = fresh.contains(b) ? drawn : 1.0;
      final whole = (at & Size.square(unit)).deflate(unit * 0.11);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: whole.center,
            width: whole.width * grown,
            height: whole.height * grown,
          ),
          const Radius.circular(4),
        ),
        Paint()..color = owner > 0 ? ball : _dark,
      );
    }

    final faint = Paint()
      ..color = court.line.withValues(alpha: 0.28)
      ..strokeWidth = 2;
    final width = max(4.0, unit * 0.08);
    for (final (l, owner) in board.drawn.indexed) {
      final (x, y) = board.startOf(l);
      final a = dot(x, y);
      final b = board.isAcross(l) ? dot(x + 1, y) : dot(x, y + 1);
      if (owner == 0) {
        canvas.drawLine(a, b, faint);
        continue;
      }
      canvas.drawLine(
        a,
        l == last ? Offset.lerp(a, b, drawn)! : b,
        Paint()
          ..color = owner > 0 ? ball : _dark
          ..strokeWidth = l == last ? width * 1.35 : width
          ..strokeCap = StrokeCap.round,
      );
    }
    final dots = Paint()..color = court.line;
    for (var y = 0; y <= board.rows; y++) {
      for (var x = 0; x <= board.columns; x++) {
        canvas.drawCircle(dot(x, y), max(4.5, unit * 0.075), dots);
      }
    }
  }

  @override
  bool shouldRepaint(_BoxesPainter old) =>
      old.drawn != drawn || old.board != board || old.unit != unit;
}
