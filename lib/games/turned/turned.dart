import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'turned_engine.dart';

final turnedOrFlipped = GameDefinition(
  id: 'turned',
  name: 'Turned or Flipped',
  category: GameCategory.space,
  skill: 'Mental rotation',
  tagline: 'The same shape, or its mirror image?',
  rules: const [
    'The second shape is the first one turned round. Sometimes it has been '
        'flipped over as well, like a reflection in a mirror. Say which.',
    'Twelve rounds, three misses. After each answer the shape turns back, so '
        'you can see for yourself.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Four squares, quarter turns',
    Difficulty.medium: 'Five squares, quarter turns',
    Difficulty.hard: 'Six squares, eighth turns',
    Difficulty.master: 'Seven squares at any angle, 8 seconds',
  },
  court: CourtPaints.clay(_art),
  build: TurnedScreen.new,
);

CourtArt _art(double s) {
  final u = s * 0.13;
  Path shape(List<Square> cells, Offset at, double turn) {
    final path = Path();
    for (final (x, y) in cells) {
      path.addRect(Rect.fromLTWH(x * u, y * u, u, u));
    }
    return path.transform(Matrix4.rotationZ(turn).storage).shift(at);
  }

  const cells = [(0, 0), (0, 1), (0, 2), (1, 2)];
  return CourtArt(
    lines: [shape(cells, Offset(s * 0.56, s * 0.42), 0.5)],
    fills: [shape(cells, Offset(s * 0.14, s * 0.18), 0)],
    ball: Offset(s * 0.5, s * 0.82),
  );
}

class TurnedScreen extends StatefulWidget {
  const TurnedScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<TurnedScreen> createState() => _TurnedScreenState();
}

class _TurnedScreenState extends State<TurnedScreen> {
  late final TurnedGame _game = TurnedGame(
    widget.run.difficulty,
    widget.run.seed,
  );
  Duration _began = Duration.zero;
  bool _answered = false;
  bool? _choice;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    _ask();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _ask() {
    _began = run.clock.elapsed;
    _answered = false;
    _choice = null;
    _timer = run.clock.schedule(_game.limit, () => _answer(null));
  }

  void _answer(bool? flipped) {
    if (_answered) return;
    _timer?.cancel();
    final used = run.clock.elapsed - _began;
    final right = _game.answer(
      flipped: flipped,
      timeLeft: 1 - used.inMilliseconds / _game.limit.inMilliseconds,
    );
    right ? run.feel.right() : run.feel.wrong();
    setState(() {
      _answered = true;
      _choice = flipped;
    });
    _timer = run.clock.schedule(
      Duration(milliseconds: right ? 1200 : 2400),
      _next,
    );
  }

  void _next() {
    if (_game.misses < TurnedGame.lives) _game.advance();
    if (!_game.isOver) {
      setState(_ask);
      return;
    }
    run.finish(
      GameOutcome(
        won: _game.won,
        score: _game.score,
        performance: _game.performance,
        headline: !_game.won
            ? 'Out of misses'
            : _game.correct == TurnedGame.rounds
            ? 'Every angle covered'
            : 'Well turned',
        facts: [
          ('Right', '${_game.correct} of ${TurnedGame.rounds}'),
          ('Misses', '${_game.misses}'),
        ],
        metrics: {'correct': _game.correct},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final court = turnedOrFlipped.court;
    final round = _game.round;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure(
          'Round',
          '${min(_game.number, TurnedGame.rounds)}/${TurnedGame.rounds}',
        ),
        Figure('Score', '${_game.score}'),
        Lives(left: TurnedGame.lives - _game.misses),
      ],
      prompt: TimeLine(
        key: ValueKey(_game.number),
        clock: run.clock,
        from: _began,
        length: _game.limit,
        color: court.accent(Theme.of(context).brightness),
        active: !_answered,
      ),
      board: Shake(
        count: _game.misses,
        child: Court(
          style: court.bare,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
            child: Column(
              children: [
                GameNote(
                  !_answered
                      ? 'Only turned, or flipped too?'
                      : round.flipped
                      ? 'It was flipped'
                      : 'It was only turned',
                  color: court.line,
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, box) {
                      final tall = box.maxHeight > box.maxWidth;
                      return Flex(
                        direction: tall ? Axis.vertical : Axis.horizontal,
                        children: [
                          Expanded(
                            child: _Shape(
                              round.shape,
                              color: court.line,
                              label: 'The shape',
                            ),
                          ),
                          Container(
                            width: tall ? double.infinity : 2,
                            height: tall ? 2 : double.infinity,
                            color: court.line.withValues(alpha: 0.4),
                          ),
                          Expanded(
                            child: TweenAnimationBuilder(
                              // A new round starts where it lies.
                              key: ValueKey(_game.number),
                              tween: Tween(
                                begin: round.degrees.toDouble(),
                                end: _answered ? 0.0 : round.degrees.toDouble(),
                              ),
                              duration: context.motion(700),
                              curve: Curves.easeInOutCubic,
                              builder: (_, degrees, _) => _Shape(
                                round.shape,
                                degrees: degrees,
                                flipped: round.flipped,
                                color: context.arena.ball,
                                label: 'The shape, moved',
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      controls: Row(
        children: [
          for (final (text, flipped) in const [
            ('Turned', false),
            ('Flipped', true),
          ])
            Expanded(
              child: AnswerButton(
                text,
                onTap: _answered ? null : () => _answer(flipped),
                verdict: !_answered
                    ? null
                    : flipped == round.flipped
                    ? true
                    : _choice == flipped
                    ? false
                    : null,
              ),
            ),
        ],
      ),
    );
  }
}

class _Shape extends StatelessWidget {
  const _Shape(
    this.cells, {
    required this.color,
    required this.label,
    this.degrees = 0,
    this.flipped = false,
  });

  final List<Square> cells;
  final Color color;
  final String label;
  final double degrees;
  final bool flipped;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    image: true,
    child: CustomPaint(
      size: Size.infinite,
      painter: _ShapePainter(cells, color, degrees, flipped),
    ),
  );
}

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.cells, this.color, this.degrees, this.flipped);

  final List<Square> cells;
  final Color color;
  final double degrees;
  final bool flipped;

  @override
  void paint(Canvas canvas, Size size) {
    final wide = cells.map((c) => c.$1).reduce(max) + 1;
    final high = cells.map((c) => c.$2).reduce(max) + 1;
    // Sized by the diagonal, so it fits at every angle.
    final unit = min(
      size.shortestSide * 0.94 / sqrt(wide * wide + high * high),
      54.0,
    );
    canvas
      ..save()
      ..translate(size.width / 2, size.height / 2)
      ..rotate(degrees * pi / 180)
      ..scale(flipped ? -1 : 1, 1)
      ..translate(-wide * unit / 2, -high * unit / 2);
    final paint = Paint()..color = color;
    for (final (x, y) in cells) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(x * unit, y * unit, unit, unit).deflate(1.5),
          const Radius.circular(3),
        ),
        paint,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ShapePainter old) =>
      old.cells != cells ||
      old.degrees != degrees ||
      old.flipped != flipped ||
      old.color != color;
}
