import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../game_definition.dart';
import '../shell/cell_grid.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'echo_engine.dart';

final echo = GameDefinition(
  id: 'echo',
  name: 'Echo',
  category: GameCategory.memory,
  skill: 'Working memory',
  tagline: 'Watch the pads, then play them back',
  rules: const [
    'The pads light up one after another. Tap them in the same order, and '
        'the run grows by one.',
    'Reach the target length to win. A wrong pad costs a life and shows you '
        'the run again.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Four pads, up to 8 in a row',
    Difficulty.medium: 'Six pads, up to 9 in a row',
    Difficulty.hard: 'Nine pads, up to 10 in a row',
    Difficulty.master: 'Nine pads, played back in reverse',
  },
  court: CourtPaints.gym(_art),
  build: EchoScreen.new,
);

CourtArt _art(double s) {
  final c = Offset(s * 0.36, s * 0.64);
  return CourtArt(
    lines: [
      for (final r in const [0.2, 0.34, 0.48])
        Path()..addArc(Rect.fromCircle(center: c, radius: s * r), -1.45, 1.33),
      Path()..addOval(Rect.fromCircle(center: c, radius: s * 0.1)),
    ],
    ball: c + Offset(s * 0.24, -s * 0.24),
  );
}

class EchoScreen extends StatefulWidget {
  const EchoScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<EchoScreen> createState() => _EchoScreenState();
}

enum _Phase { watch, repeat, between }

class _EchoScreenState extends State<EchoScreen> {
  late final EchoGame _game = EchoGame(widget.run.difficulty, widget.run.seed);
  _Phase _phase = _Phase.watch;
  int? _lit;
  int? _wrong;
  String _note = 'Watch';
  ClockTimer? _timer;
  ClockTimer? _fade;

  GameRun get run => widget.run;

  Duration get _beat =>
      Duration(milliseconds: const [520, 440, 400, 420][run.difficulty.index]);

  @override
  void initState() {
    super.initState();
    _timer = run.clock.schedule(
      const Duration(milliseconds: 700),
      () => _show(0),
    );
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fade?.cancel();
    super.dispose();
  }

  void _show(int i) {
    if (i == _game.tune.length) {
      setState(() {
        _phase = _Phase.repeat;
        _note = _game.backwards ? 'Now in reverse' : 'Your turn';
      });
      return;
    }
    run.feel.bounce();
    _flash(_game.tune[i], _beat);
    _timer = run.clock.schedule(_beat * 1.45, () => _show(i + 1));
  }

  void _flash(int pad, Duration time) {
    _fade?.cancel();
    setState(() => _lit = pad);
    _fade = run.clock.schedule(time, () => setState(() => _lit = null));
  }

  void _press(int pad) {
    if (_phase != _Phase.repeat) return;
    switch (_game.press(pad)) {
      case Repeat.hit:
        run.feel.tap();
        _flash(pad, const Duration(milliseconds: 160));
      case Repeat.complete:
        run.feel.right();
        _flash(pad, const Duration(milliseconds: 260));
        _pause('${_game.longest} in a row');
      case Repeat.miss:
        run.feel.wrong();
        _wrong = pad;
        _pause(_game.isOver ? 'That was the last life' : 'Not that one');
    }
  }

  void _pause(String note) {
    setState(() {
      _phase = _Phase.between;
      _note = note;
    });
    _timer = run.clock.schedule(const Duration(milliseconds: 1100), () {
      if (_game.isOver) {
        _finish();
        return;
      }
      if (_wrong == null) _game.advance();
      setState(() {
        _wrong = null;
        _phase = _Phase.watch;
        _note = 'Watch';
      });
      _timer = run.clock.schedule(
        const Duration(milliseconds: 500),
        () => _show(0),
      );
    });
  }

  void _finish() => run.finish(
    GameOutcome(
      won: _game.won,
      score: _game.score,
      performance: _game.performance,
      headline: !_game.won
          ? 'The run ends here'
          : _game.misses == 0
          ? 'Perfect echo'
          : 'Played it back',
      facts: [
        ('Longest run', '${_game.longest}'),
        ('Misses', '${_game.misses}'),
      ],
      metrics: {'longest': _game.longest},
    ),
  );

  @override
  Widget build(BuildContext context) {
    final court = echo.court;
    final c = context.arena;
    final columns = const [2, 2, 3, 3][run.difficulty.index];
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Length', '${_game.tune.length}/${_game.target}'),
        Figure('Score', '${_game.score}'),
        Lives(left: EchoGame.lives - _game.misses),
      ],
      prompt: GameNote(_note),
      board: Shake(
        count: _game.misses,
        child: CellGrid(
          court: court,
          columns: columns,
          rows: _game.pads ~/ columns,
          instant: true,
          onTap: _press,
          label: (i) => 'Pad ${i + 1}${_lit == i ? ', lit' : ''}',
          cell: (i, side) => AnimatedContainer(
            // On at once, off gently.
            duration: _lit == i ? Duration.zero : context.motion(180),
            margin: EdgeInsets.all(side * 0.05),
            decoration: BoxDecoration(
              color: _wrong == i
                  ? c.danger
                  : _lit == i
                  ? Colors.white
                  : court.paint,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: court.line, width: 2),
            ),
            alignment: Alignment.center,
            child: Container(
              width: side * 0.26,
              height: side * 0.26,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _lit == i ? court.line : null,
                border: Border.all(color: court.line, width: 2),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
