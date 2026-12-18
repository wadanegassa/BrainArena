import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'target_engine.dart';

final targetNumber = GameDefinition(
  id: 'target',
  name: 'Make the Number',
  category: GameCategory.numbers,
  skill: 'Number sense',
  tagline: 'Reach the target from what you are given',
  rules: const [
    'Tap a number, a sign, then another number to join the two. Keep joining '
        'until one of them is the target. You need not use them all.',
    'Five targets. Running out of time or skipping costs one of three lives, '
        'and you always see a way it could be done.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Three numbers, no dividing needed',
    Difficulty.medium: 'Four numbers',
    Difficulty.hard: 'Five numbers, one of them big',
    Difficulty.master: 'Six numbers, targets up to 900',
  },
  court: CourtPaints.track(_art),
  build: TargetScreen.new,
);

CourtArt _art(double s) {
  final c = Offset(s * 0.6, s * 0.42);
  return CourtArt(
    lines: [
      for (final r in const [0.12, 0.22, 0.32])
        Path()..addOval(Rect.fromCircle(center: c, radius: s * r)),
      // Two throws coming in.
      Path()
        ..moveTo(s * 0.08, s * 0.92)
        ..lineTo(c.dx - s * 0.23, c.dy + s * 0.23),
      Path()
        ..moveTo(s * 0.3, s * 0.95)
        ..lineTo(c.dx - s * 0.1, c.dy + s * 0.31),
    ],
    ball: c,
  );
}

class TargetScreen extends StatefulWidget {
  const TargetScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<TargetScreen> createState() => _TargetScreenState();
}

enum _Phase { play, right, reveal }

class _TargetScreenState extends State<TargetScreen> {
  late final TargetGame _game = TargetGame(
    widget.run.difficulty,
    widget.run.seed,
  );
  Duration _began = Duration.zero;
  _Phase _phase = _Phase.play;
  int? _first;
  Op? _op;
  String? _problem;
  int _slips = 0;
  final List<String> _steps = [];
  ClockTimer? _bell;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    _serve();
  }

  @override
  void dispose() {
    _bell?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  void _serve() {
    _began = run.clock.elapsed;
    _phase = _Phase.play;
    _first = null;
    _op = null;
    _problem = null;
    _steps.clear();
    _bell = run.clock.schedule(_game.limit, _giveUp);
  }

  void _pick(int i) {
    if (_phase != _Phase.play || _game.tiles[i] == null) return;
    final first = _first;
    final op = _op;
    if (first == null || op == null || first == i) {
      run.feel.tap();
      setState(() {
        _first = first == i ? null : i;
        _op = first == i ? null : _op;
        _problem = null;
      });
      return;
    }
    final (a, b) = (_game.tiles[first]!, _game.tiles[i]!);
    if (!_game.join(first, i, op)) {
      run.feel.wrong();
      setState(() {
        _slips++;
        _problem = op == Op.divide
            ? '$a ÷ $b is not a whole number'
            : op == Op.subtract
            ? '$a − $b is not above zero'
            : 'That is too big';
      });
      return;
    }
    _steps.add('$a ${op.sign} $b = ${_game.tiles[i]}');
    _op = null;
    _problem = null;
    // The result stays picked, ready for the next sign.
    _first = i;
    if (!_game.reached) {
      run.feel.bounce();
      setState(() {});
      return;
    }
    final used = run.clock.elapsed - _began;
    _game.solve(1 - used.inMilliseconds / _game.limit.inMilliseconds);
    run.feel.right();
    _close(_Phase.right, 1000);
  }

  void _giveUp() {
    if (_phase != _Phase.play) return;
    _game.timeUp();
    run.feel.wrong();
    _close(_Phase.reveal, 3600);
  }

  void _close(_Phase phase, int ms) {
    _bell?.cancel();
    setState(() => _phase = phase);
    _timer = run.clock.schedule(Duration(milliseconds: ms), _next);
  }

  void _next() {
    if (_game.misses < TargetGame.lives) _game.advance();
    if (!_game.isOver) {
      setState(_serve);
      return;
    }
    run.finish(
      GameOutcome(
        won: _game.won,
        score: _game.score,
        performance: _game.performance,
        headline: !_game.won
            ? 'Off target'
            : _game.solved == TargetGame.rounds
            ? 'Every target hit'
            : 'Good arithmetic',
        facts: [
          ('Targets hit', '${_game.solved} of ${TargetGame.rounds}'),
          ('Misses', '${_game.misses}'),
        ],
        metrics: {'solved': _game.solved},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final court = targetNumber.court;
    final open = _phase == _Phase.play;
    final reveal = _phase == _Phase.reveal;
    final steps = reveal ? _game.round.solution : _steps;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure(
          'Target',
          '${min(_game.number, TargetGame.rounds)}/${TargetGame.rounds}',
        ),
        Figure('Score', '${_game.score}'),
        Lives(left: TargetGame.lives - _game.misses),
      ],
      prompt: TimeLine(
        key: ValueKey(_game.number),
        clock: run.clock,
        from: _began,
        length: _game.limit,
        color: court.accent(Theme.of(context).brightness),
        active: open,
      ),
      board: Shake(
        count: _slips,
        child: Court(
          style: court.bare,
          child: SizedBox.expand(
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Column(
                    children: [
                      Text(
                        _problem ??
                            switch (_phase) {
                              _Phase.play => 'Make',
                              _Phase.right => 'Got it',
                              _Phase.reveal => 'One way there',
                            },
                        style: ArenaType.bodyStrong.copyWith(color: court.line),
                      ),
                      const SizedBox(height: 4),
                      AnimatedContainer(
                        duration: context.motion(200),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 6,
                        ),
                        color: _phase == _Phase.right
                            ? court.line
                            : court.paint,
                        child: Text(
                          '${_game.round.target}',
                          style: ArenaType.score(96).copyWith(
                            color: _phase == _Phase.right
                                ? court.surround
                                : court.line,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final s in steps)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            s,
                            style: ArenaType.digit(
                              20,
                            ).copyWith(color: court.line),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
      controls: Column(
        children: [
          for (var start = 0; start < _game.tiles.length; start += _perRow)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (
                  var i = start;
                  i < min(start + _perRow, _game.tiles.length);
                  i++
                )
                  Expanded(child: _tile(i)),
              ],
            ),
          const SizedBox(height: 4),
          Row(
            children: [for (final op in Op.values) Expanded(child: _sign(op))],
          ),
          Row(
            children: [
              GameTool(
                Icons.undo_rounded,
                'Undo',
                onTap: open && _game.canUndo
                    ? () {
                        run.feel.tap();
                        setState(() {
                          _game.undo();
                          _steps.removeLast();
                          _first = null;
                          _op = null;
                          _problem = null;
                        });
                      }
                    : null,
              ),
              GameTool(
                Icons.skip_next_rounded,
                'Skip',
                onTap: open ? _giveUp : null,
              ),
            ],
          ),
        ],
      ),
    );
  }

  int get _perRow => _game.tiles.length > 4 ? 3 : _game.tiles.length;

  Widget _tile(int i) {
    final c = context.arena;
    final value = _game.tiles[i];
    final picked = _first == i;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Pressable(
        key: ValueKey('tile-$i'),
        label: value == null ? 'Used' : '$value',
        selected: picked,
        scale: 0.94,
        onTap: value == null || _phase != _Phase.play ? null : () => _pick(i),
        child: AnimatedContainer(
          duration: context.motion(140),
          height: 58,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: ShapeDecoration(
            color: value == null
                ? c.raised.withValues(alpha: 0.5)
                : picked
                ? c.ink
                : c.surface,
            shape: const StadiumBorder(),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value == null ? '' : '$value',
              style: ArenaType.digit(
                28,
                weight: 700,
              ).copyWith(color: picked ? c.ground : c.ink),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sign(Op op) {
    final c = context.arena;
    final picked = _op == op;
    final ready = _phase == _Phase.play && _first != null;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Pressable(
        key: ValueKey('op-${op.name}'),
        label: switch (op) {
          Op.add => 'Plus',
          Op.subtract => 'Minus',
          Op.times => 'Times',
          Op.divide => 'Divided by',
        },
        selected: picked,
        scale: 0.94,
        onTap: ready
            ? () {
                run.feel.tap();
                setState(() {
                  _op = picked ? null : op;
                  _problem = null;
                });
              }
            : null,
        child: Opacity(
          opacity: ready ? 1 : 0.4,
          child: Container(
            height: 48,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: picked ? c.ink : c.raised,
              shape: const StadiumBorder(),
            ),
            child: Text(
              op.sign,
              style: ArenaType.digit(
                26,
              ).copyWith(color: picked ? c.ground : c.ink),
            ),
          ),
        ),
      ),
    );
  }
}
