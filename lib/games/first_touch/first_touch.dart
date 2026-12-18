import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'touch_engine.dart';

final firstTouch = GameDefinition(
  id: 'touch',
  name: 'First Touch',
  category: GameCategory.focus,
  skill: 'Reaction',
  tagline: 'Touch the right ball, fast',
  rules: const [
    'Balls appear for a moment. Touch the solid one as quickly as you can '
        'and leave the hollow ones alone.',
    'Thirty serves, getting faster. Get 21 right to win. Sometimes there is '
        'nothing to touch, so look before you leap.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'One ball, at most one decoy',
    Difficulty.medium: 'More decoys, and empty serves',
    Difficulty.hard: 'The call switches every six serves',
    Difficulty.master: 'Faster, and it switches every four',
  },
  court: CourtPaints.squash(_art),
  build: TouchScreen.new,
);

CourtArt _art(double s) {
  Path ring(double x, double y, double r) =>
      Path()
        ..addOval(Rect.fromCircle(center: Offset(x * s, y * s), radius: r * s));
  Path line(double x1, double y1, double x2, double y2) => Path()
    ..moveTo(x1 * s, y1 * s)
    ..lineTo(x2 * s, y2 * s);
  return CourtArt(
    lines: [
      line(0, 0.62, 1, 0.62),
      line(0.5, 0.62, 0.5, 1),
      line(0, 0.2, 1, 0.2),
      ring(0.66, 0.41, 0.09),
      ring(0.66, 0.41, 0.15),
      ring(0.24, 0.41, 0.045),
      ring(0.78, 0.8, 0.045),
    ],
    ball: Offset(0.66 * s, 0.41 * s),
  );
}

class TouchScreen extends StatefulWidget {
  const TouchScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<TouchScreen> createState() => _TouchScreenState();
}

class _TouchScreenState extends State<TouchScreen> {
  late final TouchGame _game = TouchGame(
    widget.run.difficulty,
    widget.run.seed,
  );
  final Random _wait = Random();
  bool _showing = false;
  Duration _shownAt = Duration.zero;
  int? _struck;
  bool _fault = false;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    _prepare(first: true);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _prepare({bool first = false}) {
    _showing = false;
    _struck = null;
    _fault = false;
    // An uneven rhythm, so nobody can tap to a beat.
    final pause = first
        ? 1300
        : (_game.callChanges ? 1300 : 350) + _wait.nextInt(450);
    _timer = run.clock.schedule(Duration(milliseconds: pause), () {
      setState(() {
        _showing = true;
        _shownAt = run.clock.elapsed;
      });
      _timer = run.clock.schedule(_game.serve.visible, _expire);
    });
  }

  void _touch(int spot) {
    if (!_showing || _struck != null) return;
    final serve = _game.serve;
    // Bare court is forgiven; only a ball can be the wrong ball.
    if (!serve.solid.contains(spot) && !serve.hollow.contains(spot)) return;
    _timer?.cancel();
    final result = _game.touch(spot, run.clock.elapsed - _shownAt);
    _answer(result, spot);
  }

  void _expire() => _answer(_game.expire(), null);

  void _answer(Touch result, int? spot) {
    final fault = result == Touch.fault;
    if (fault) {
      run.feel.wrong();
    } else if (spot != null) {
      run.feel.bounce();
    }
    setState(() {
      _struck = spot ?? -1;
      _fault = fault;
    });
    _timer = run.clock.schedule(
      Duration(milliseconds: fault ? 450 : 130),
      _next,
    );
  }

  void _next() {
    _game.advance();
    if (!_game.isOver) {
      setState(_prepare);
      return;
    }
    final reaction = _game.reaction;
    run.finish(
      GameOutcome(
        won: _game.won,
        score: _game.score,
        performance: _game.performance,
        headline: !_game.won
            ? 'Too many faults'
            : _game.faults == 0
            ? 'Not one fault'
            : 'Quick hands',
        facts: [
          ('Right', '${_game.correct} of ${TouchGame.serves}'),
          ('Reaction', reaction == null ? 'None' : '$reaction ms'),
          ('Best run', '${_game.bestStreak}'),
        ],
        metrics: {
          'correct': _game.correct,
          'faults': _game.faults,
          'reaction': ?reaction,
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final court = firstTouch.court;
    final serve = _game.serve;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure(
          'Serve',
          '${min(_game.number, TouchGame.serves)}/${TouchGame.serves}',
        ),
        Figure('Score', '${_game.score}'),
        Figure('Right', '${_game.correct}'),
      ],
      prompt: Semantics(
        liveRegion: true,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox.square(
              dimension: 26,
              child: _Ball(solid: !serve.wantsHollow, onNeutral: true),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  serve.wantsHollow
                      ? 'Touch the hollow ball'
                      : 'Touch the solid ball',
                  style: ArenaType.prompt,
                ),
              ),
            ),
          ],
        ),
      ),
      board: AspectRatio(
        aspectRatio: TouchGame.columns / TouchGame.rows,
        child: Court(
          style: _fault
              ? CourtStyle(
                  paint: court.surround,
                  surround: court.surround,
                  line: court.line,
                  art: court.bare.art,
                )
              : court.bare,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                for (var y = 0; y < TouchGame.rows; y++)
                  Expanded(
                    child: Row(
                      children: [
                        for (var x = 0; x < TouchGame.columns; x++)
                          Expanded(child: _spot(y * TouchGame.columns + x)),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _spot(int i) {
    final serve = _game.serve;
    final solid = serve.solid.contains(i);
    final ball = _showing && (solid || serve.hollow.contains(i));
    final gone = _struck == i && !_fault;
    return Semantics(
      button: ball,
      label: ball ? (solid ? 'Solid ball' : 'Hollow ball') : null,
      onTap: ball ? () => _touch(i) : null,
      // On contact rather than on release: this is a race.
      child: Listener(
        key: ValueKey('spot-$i'),
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _touch(i),
        child: Center(
          child: !ball
              ? const SizedBox.expand()
              : TweenAnimationBuilder(
                  key: ValueKey((_game.number, i)),
                  tween: Tween(begin: 0.6, end: gone ? 1.3 : 1.0),
                  duration: context.motion(90),
                  builder: (_, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: FractionallySizedBox(
                    widthFactor: 0.72,
                    heightFactor: 0.72,
                    child: _Ball(solid: solid, crossed: _struck == i && _fault),
                  ),
                ),
        ),
      ),
    );
  }
}

class _Ball extends StatelessWidget {
  const _Ball({
    required this.solid,
    this.crossed = false,
    this.onNeutral = false,
  });

  final bool solid;
  final bool crossed;

  /// On the page rather than on a court, where a yellow ring would be faint.
  final bool onNeutral;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (_, box) => Container(
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: solid ? c.ball : null,
            border: Border.all(
              color: onNeutral ? c.ink : c.ball,
              width: max(2, box.biggest.shortestSide * 0.1),
            ),
          ),
          child: crossed
              ? FittedBox(
                  child: Icon(
                    Icons.close_rounded,
                    color: solid ? const Color(0xFF13201F) : Colors.white,
                  ),
                )
              : null,
        ),
      ),
    );
  }
}
