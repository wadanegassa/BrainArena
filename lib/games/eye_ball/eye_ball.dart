import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'eye_engine.dart';

final eyeOnTheBall = GameDefinition(
  id: 'eye',
  name: 'Eye on the Ball',
  category: GameCategory.focus,
  skill: 'Divided attention',
  tagline: 'Follow your balls through the crowd',
  rules: const [
    'A few balls light up yellow, then turn white like the rest and start '
        'to move. Keep track of them all.',
    'When they stop, tap the ones that were yellow. There are six rounds and '
        'three misses, and one more ball to follow from halfway.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Two among six',
    Difficulty.medium: 'Three among eight, a little faster',
    Difficulty.hard: 'Three among nine, fast',
    Difficulty.master: 'Four among eleven, very fast',
  },
  court: CourtPaints.squash(_art),
  build: EyeScreen.new,
);

CourtArt _art(double s) {
  Path disc(double x, double y) => Path()
    ..addOval(Rect.fromCircle(center: Offset(s * x, s * y), radius: s * 0.05));
  return CourtArt(
    lines: [
      disc(0.22, 0.28),
      disc(0.5, 0.2),
      disc(0.78, 0.36),
      disc(0.32, 0.6),
      disc(0.56, 0.5),
      // The way the yellow one came.
      Path()
        ..moveTo(s * 0.14, s * 0.84)
        ..lineTo(s * 0.44, s * 0.8)
        ..lineTo(s * 0.67, s * 0.72),
    ],
    ball: Offset(s * 0.73, s * 0.7),
  );
}

class EyeScreen extends StatefulWidget {
  const EyeScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<EyeScreen> createState() => _EyeScreenState();
}

enum _Phase { mark, move, pick, between }

class _EyeScreenState extends State<EyeScreen>
    with SingleTickerProviderStateMixin {
  late final EyeGame _game = EyeGame(widget.run.difficulty, widget.run.seed);
  late final Ticker _ticker;
  final ValueNotifier<int> _ticks = ValueNotifier(0);
  _Phase _phase = _Phase.mark;
  Duration _began = Duration.zero;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    // Not lazily: leaving before the balls move would create it in dispose.
    _ticker = createTicker((_) => _follow());
    _mark();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _ticker.dispose();
    _ticks.dispose();
    super.dispose();
  }

  void _mark() {
    _phase = _Phase.mark;
    _timer = run.clock.schedule(const Duration(milliseconds: 1900), () {
      _began = run.clock.elapsed;
      _ticks.value = 0;
      setState(() => _phase = _Phase.move);
      _ticker.start();
    });
  }

  /// Catches up with the game clock, so pausing freezes the balls.
  void _follow() {
    final gone = run.clock.elapsed - _began;
    final whole = _game.travel.inMicroseconds ~/ EyeGame.step.inMicroseconds;
    final due = (gone.inMicroseconds ~/ EyeGame.step.inMicroseconds).clamp(
      0,
      whole,
    );
    var ticks = _ticks.value;
    while (ticks < due) {
      _game.tick();
      ticks++;
    }
    _ticks.value = ticks;
    if (ticks < whole) return;
    _ticker.stop();
    run.feel.bounce();
    setState(() => _phase = _Phase.pick);
  }

  void _pick(int ball) {
    if (_phase != _Phase.pick || _game.picked.contains(ball)) return;
    _game.pick(ball) ? run.feel.tap() : run.feel.wrong();
    setState(() {});
    if (!_game.roundDone) return;
    if (_game.misses < EyeGame.lives) run.feel.right();
    setState(() => _phase = _Phase.between);
    _timer = run.clock.schedule(
      Duration(milliseconds: _game.misses < EyeGame.lives ? 1000 : 2000),
      () {
        if (_game.misses < EyeGame.lives) _game.advance();
        _game.isOver ? _finish() : setState(_mark);
      },
    );
  }

  void _finish() => run.finish(
    GameOutcome(
      won: _game.won,
      score: _game.score,
      performance: _game.performance,
      headline: !_game.won
          ? 'Lost in the crowd'
          : _game.misses == 0
          ? 'Never blinked'
          : 'Sharp eyes',
      facts: [
        ('Balls found', '${_game.correct}'),
        ('Misses', '${_game.misses}'),
      ],
      metrics: {'found': _game.correct, 'misses': _game.misses},
    ),
  );

  @override
  Widget build(BuildContext context) {
    final court = eyeOnTheBall.court;
    final left = _game.targets - _game.picked.where(_game.isTarget).length;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure(
          'Round',
          '${_game.number.clamp(1, EyeGame.rounds)}/${EyeGame.rounds}',
        ),
        Figure('Score', '${_game.score}'),
        Lives(left: EyeGame.lives - _game.misses),
      ],
      prompt: GameNote(switch (_phase) {
        _Phase.mark => 'Follow these ${_game.targets}',
        _Phase.move => 'Keep watching',
        _Phase.pick => 'Where are they? $left to find',
        _Phase.between =>
          _game.misses < EyeGame.lives ? 'All found' : 'Here they were',
      }),
      board: Shake(
        count: _game.misses,
        child: AspectRatio(
          aspectRatio: 1 / EyeGame.height,
          child: Court(
            style: court.bare,
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: LayoutBuilder(
                builder: (context, box) {
                  // The padding shifts the shape a little off true.
                  final w = [
                    box.maxWidth,
                    box.maxHeight / EyeGame.height,
                  ].reduce((a, b) => a < b ? a : b);
                  return Center(
                    child: SizedBox(
                      width: w,
                      height: w * EyeGame.height,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (d) {
                          final ball = _game.at(
                            d.localPosition.dx / w,
                            d.localPosition.dy / w,
                          );
                          if (ball != null) _pick(ball);
                        },
                        child: ValueListenableBuilder(
                          valueListenable: _ticks,
                          builder: (_, _, _) => Stack(
                            clipBehavior: Clip.none,
                            children: [
                              for (var i = 0; i < _game.balls.length; i++)
                                Positioned(
                                  left: (_game.balls[i].x - EyeGame.radius) * w,
                                  top: (_game.balls[i].y - EyeGame.radius) * w,
                                  width: EyeGame.radius * 2 * w,
                                  height: EyeGame.radius * 2 * w,
                                  child: _ball(i),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _ball(int i) {
    final c = context.arena;
    final court = eyeOnTheBall.court;
    final picked = _game.picked.contains(i);
    final shown =
        _game.isTarget(i) &&
        (_phase == _Phase.mark || _phase == _Phase.between || picked);
    final wrong = picked && !_game.isTarget(i);
    return Semantics(
      key: ValueKey('ball-$i'),
      button: _phase == _Phase.pick,
      label:
          'Ball ${i + 1}${shown
              ? ', yours'
              : wrong
              ? ', not yours'
              : ''}',
      onTap: _phase == _Phase.pick ? () => _pick(i) : null,
      child: AnimatedContainer(
        duration: context.motion(200),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: shown
              ? c.ball
              : wrong
              ? court.surround
              : court.line,
          border: wrong ? Border.all(color: court.line, width: 2) : null,
        ),
        child: wrong
            ? FittedBox(child: Icon(Icons.close_rounded, color: court.line))
            : shown && _phase != _Phase.mark
            ? FittedBox(
                child: Icon(Icons.check_rounded, color: ArenaColors.light.ink),
              )
            : null,
      ),
    );
  }
}
