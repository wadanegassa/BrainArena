import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'weigh_engine.dart';

final weighUp = GameDefinition(
  id: 'weigh',
  name: 'Weigh It Up',
  category: GameCategory.numbers,
  skill: 'Estimation',
  tagline: 'Which side is heavier?',
  rules: const [
    'Two sums hang from a beam. Tap the one that comes to more. A good '
        'estimate is often quicker than working it out.',
    'Fifteen rounds, three misses. Quick answers score more.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Adding and taking away, 10 seconds',
    Difficulty.medium: 'Times tables too, 9 seconds',
    Difficulty.hard: 'Bigger multiplication, closer calls',
    Difficulty.master: 'Percentages, and very little in it',
  },
  court: CourtPaints.track(_art),
  build: WeighScreen.new,
);

CourtArt _art(double s) {
  Offset p(double x, double y) => Offset(s * x, s * y);
  Path line(Offset a, Offset b) => Path()
    ..moveTo(a.dx, a.dy)
    ..lineTo(b.dx, b.dy);
  return CourtArt(
    lines: [
      line(p(0.2, 0.36), p(0.8, 0.24)),
      line(p(0.5, 0.3), p(0.5, 0.84)),
      line(p(0.36, 0.84), p(0.64, 0.84)),
      line(p(0.2, 0.36), p(0.2, 0.5)),
      line(p(0.8, 0.24), p(0.8, 0.38)),
      Path()..addRect(Rect.fromLTWH(s * 0.69, s * 0.38, s * 0.22, s * 0.16)),
    ],
    fills: [
      Path()..addRect(Rect.fromLTWH(s * 0.08, s * 0.5, s * 0.24, s * 0.2)),
    ],
    ball: p(0.5, 0.3),
  );
}

class WeighScreen extends StatefulWidget {
  const WeighScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<WeighScreen> createState() => _WeighScreenState();
}

class _WeighScreenState extends State<WeighScreen> {
  late final WeighGame _game = WeighGame(
    widget.run.difficulty,
    widget.run.seed,
  );
  Duration _began = Duration.zero;
  bool _answered = false;

  /// Whether the left side was chosen; null if time ran out.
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

  void _answer(bool? left) {
    if (_answered) return;
    _timer?.cancel();
    final used = run.clock.elapsed - _began;
    final right = _game.answer(
      left: left,
      timeLeft: 1 - used.inMilliseconds / _game.limit.inMilliseconds,
    );
    right ? run.feel.right() : run.feel.wrong();
    setState(() {
      _answered = true;
      _choice = left;
    });
    _timer = run.clock.schedule(
      Duration(milliseconds: right ? 1000 : 2200),
      _next,
    );
  }

  void _next() {
    if (_game.misses < WeighGame.lives) _game.advance();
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
            : _game.correct == WeighGame.rounds
            ? 'Perfectly weighed'
            : 'A good eye for size',
        facts: [
          ('Right', '${_game.correct} of ${WeighGame.rounds}'),
          ('Misses', '${_game.misses}'),
        ],
        metrics: {'correct': _game.correct},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final court = weighUp.court;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure(
          'Round',
          '${min(_game.number, WeighGame.rounds)}/${WeighGame.rounds}',
        ),
        Figure('Score', '${_game.score}'),
        Lives(left: WeighGame.lives - _game.misses),
      ],
      prompt: TimeLine(
        key: ValueKey(_game.number),
        clock: run.clock,
        from: _began,
        length: _game.limit,
        color: court.accent(Theme.of(context).brightness),
        active: !_answered,
      ),
      board: ConstrainedBox(
        constraints: const BoxConstraints(maxHeight: 460),
        child: Shake(
          count: _game.misses,
          child: Court(
            style: court.bare,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
              child: Column(
                children: [
                  GameNote('Which side is heavier?', color: court.line),
                  Expanded(
                    child: TweenAnimationBuilder(
                      tween: Tween(
                        end: !_answered
                            ? 0.0
                            : _game.leftIsHeavier
                            ? -1.0
                            : 1.0,
                      ),
                      duration: context.motion(520),
                      curve: Curves.easeOutBack,
                      builder: (_, tilt, _) => _beam(tilt),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _beam(double tilt) => LayoutBuilder(
    builder: (context, box) {
      final (w, h) = (box.maxWidth, box.maxHeight);
      final pan = Size(min(w * 0.46, 200), min(h * 0.36, 120));
      final arm = w / 2 - pan.width / 2;
      final hub = Offset(w / 2, h * 0.2);
      final drop = h * 0.09 * tilt;
      final rope = h * 0.2;
      return Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: _BeamPainter(
                hub: hub,
                arm: arm,
                drop: drop,
                rope: rope,
                foot: h * 0.96,
                line: weighUp.court.line,
                ball: context.arena.ball,
              ),
            ),
          ),
          for (final left in const [true, false])
            Positioned(
              left: hub.dx + (left ? -arm : arm) - pan.width / 2,
              top: hub.dy + (left ? -drop : drop) + rope,
              width: pan.width,
              height: pan.height,
              child: _pan(left),
            ),
        ],
      );
    },
  );

  Widget _pan(bool left) {
    final court = weighUp.court;
    final c = context.arena;
    final weight = left ? _game.left : _game.right;
    final heavier = _answered && left == _game.leftIsHeavier;
    final wrong = _answered && _choice == left && !heavier;
    final ink = heavier
        ? ArenaColors.light.ink
        : _answered
        ? court.line
        : court.surround;
    return Pressable(
      key: ValueKey(left ? 'left' : 'right'),
      label:
          '${left ? 'Left' : 'Right'}: ${weight.text}'
          '${_answered ? ', ${weight.value}' : ''}'
          '${heavier
              ? ', heavier'
              : wrong
              ? ', wrong'
              : ''}',
      onTap: _answered ? null : () => _answer(left),
      child: AnimatedContainer(
        duration: context.motion(160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: heavier
              ? c.ball
              : _answered
              ? court.surround
              : court.line,
          borderRadius: BorderRadius.circular(5),
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (wrong) Icon(Icons.close_rounded, color: ink),
                  Text(
                    weight.text,
                    style: ArenaType.score(38).copyWith(color: ink),
                  ),
                ],
              ),
              if (_answered)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '= ${weight.value}',
                    style: ArenaType.heading.copyWith(color: ink),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BeamPainter extends CustomPainter {
  _BeamPainter({
    required this.hub,
    required this.arm,
    required this.drop,
    required this.rope,
    required this.foot,
    required this.line,
    required this.ball,
  });

  final Offset hub;
  final double arm;
  final double drop;
  final double rope;
  final double foot;
  final Color line;
  final Color ball;

  @override
  void paint(Canvas canvas, Size size) {
    final stroke = Paint()
      ..color = line
      ..strokeWidth = 3
      ..strokeCap = StrokeCap.round;
    final left = hub + Offset(-arm, -drop);
    final right = hub + Offset(arm, drop);
    canvas
      ..drawLine(hub, Offset(hub.dx, foot), stroke)
      ..drawLine(Offset(hub.dx - 36, foot), Offset(hub.dx + 36, foot), stroke)
      ..drawLine(left, right, stroke)
      ..drawLine(left, left + Offset(0, rope), stroke)
      ..drawLine(right, right + Offset(0, rope), stroke)
      ..drawCircle(hub, 9, Paint()..color = ball);
  }

  @override
  bool shouldRepaint(_BeamPainter old) =>
      old.drop != drop || old.hub != hub || old.arm != arm || old.foot != foot;
}
