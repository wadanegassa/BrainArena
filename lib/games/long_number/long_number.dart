import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import '../shell/keypad.dart';
import 'digits_engine.dart';

final longNumber = GameDefinition(
  id: 'digits',
  name: 'Long Number',
  category: GameCategory.memory,
  skill: 'Short-term memory',
  tagline: 'Hold a number in mind, then type it',
  rules: const [
    'A number appears for a moment. When it is gone, type it from memory.',
    'Ten numbers. Each success makes the next one a digit longer, and each '
        'miss makes it shorter and costs one of three lives.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Starts at three digits',
    Difficulty.medium: 'Starts at four digits, shown briefly',
    Difficulty.hard: 'Type it backwards',
    Difficulty.master: 'Backwards, longer and faster',
  },
  court: CourtPaints.gym(_art),
  build: DigitsScreen.new,
);

CourtArt _art(double s) => CourtArt(
  // A scoreboard whose last figures have gone.
  lines: [
    Path()..addRect(Rect.fromLTWH(s * 0.12, s * 0.34, s * 0.76, s * 0.32)),
    for (var i = 1; i < 4; i++)
      Path()
        ..moveTo(s * (0.12 + 0.19 * i), s * 0.34)
        ..lineTo(s * (0.12 + 0.19 * i), s * 0.66),
    Path()
      ..moveTo(s * 0.18, s * 0.44)
      ..lineTo(s * 0.22, s * 0.4)
      ..lineTo(s * 0.22, s * 0.6),
    Path()
      ..moveTo(s * 0.36, s * 0.4)
      ..lineTo(s * 0.45, s * 0.4)
      ..lineTo(s * 0.39, s * 0.6),
  ],
  ball: Offset(s * 0.785, s * 0.5),
);

class DigitsScreen extends StatefulWidget {
  const DigitsScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<DigitsScreen> createState() => _DigitsScreenState();
}

enum _Phase { ready, show, type, judged }

class _DigitsScreenState extends State<DigitsScreen> {
  late final DigitsGame _game = DigitsGame(
    widget.run.difficulty,
    widget.run.seed,
  );
  _Phase _phase = _Phase.ready;
  Duration _began = Duration.zero;
  bool _right = false;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    _ready();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _ready() {
    _phase = _Phase.ready;
    _timer = run.clock.schedule(const Duration(milliseconds: 700), () {
      setState(() {
        _phase = _Phase.show;
        _began = run.clock.elapsed;
      });
      _timer = run.clock.schedule(
        _game.showFor,
        () => setState(() => _phase = _Phase.type),
      );
    });
  }

  void _press(int digit) {
    if (_phase != _Phase.type) return;
    final verdict = _game.press(digit);
    if (verdict == null) {
      run.feel.tap();
      setState(() {});
      return;
    }
    verdict ? run.feel.right() : run.feel.wrong();
    setState(() {
      _phase = _Phase.judged;
      _right = verdict;
    });
    _timer = run.clock.schedule(
      Duration(milliseconds: verdict ? 800 : 2200),
      () {
        _game.advance(success: verdict);
        _game.isOver ? _finish() : setState(_ready);
      },
    );
  }

  void _finish() => run.finish(
    GameOutcome(
      won: _game.won,
      score: _game.score,
      performance: _game.performance,
      headline: !_game.won
          ? 'Slipped away'
          : _game.recalled == DigitsGame.rounds
          ? 'Total recall'
          : 'Well remembered',
      facts: [
        ('Recalled', '${_game.recalled} of ${DigitsGame.rounds}'),
        ('Longest', '${_game.longest} digits'),
      ],
      metrics: {'longest': _game.longest, 'recalled': _game.recalled},
    ),
  );

  @override
  Widget build(BuildContext context) {
    final court = longNumber.court;
    final showing = _phase == _Phase.show;
    final wrong = _phase == _Phase.judged && !_right;
    final digits = showing
        ? _game.shown
        : wrong
        ? _game.answer
        : _phase == _Phase.ready
        ? ''
        : _game.typed;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure(
          'Number',
          '${min(_game.number, DigitsGame.rounds)}/${DigitsGame.rounds}',
        ),
        Figure('Score', '${_game.score}'),
        Lives(left: DigitsGame.lives - _game.misses),
      ],
      prompt: TimeLine(
        key: ValueKey('${_game.number}$showing'),
        clock: run.clock,
        from: showing ? _began : run.clock.elapsed,
        length: _game.showFor,
        color: court.accent(Theme.of(context).brightness),
        active: showing,
      ),
      board: Shake(
        count: _game.misses,
        child: Court(
          style: court.bare,
          child: SizedBox.expand(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: Semantics(
                        liveRegion: true,
                        label: digits.split('').join(' '),
                        excludeSemantics: true,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            children: [
                              for (var i = 0; i < _game.shown.length; i++)
                                _Figure(
                                  i < digits.length ? digits[i] : '',
                                  court: court,
                                  solid: showing || _phase == _Phase.judged,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    switch (_phase) {
                      _Phase.ready => 'Get ready',
                      _Phase.show => 'Remember',
                      _Phase.type =>
                        _game.backwards
                            ? 'Type it backwards, last digit first'
                            : 'What was it?',
                      _Phase.judged =>
                        _right ? 'Right' : 'You typed ${_game.typed}',
                    },
                    textAlign: TextAlign.center,
                    style: ArenaType.bodyStrong.copyWith(color: court.line),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      controls: AnimatedOpacity(
        duration: context.motion(160),
        opacity: _phase == _Phase.type ? 1 : 0.4,
        child: Keypad(
          onDigit: _press,
          onBack: () {
            if (_phase == _Phase.type) setState(_game.backspace);
          },
        ),
      ),
    );
  }
}

class _Figure extends StatelessWidget {
  const _Figure(this.text, {required this.court, required this.solid});
  final String text;
  final CourtStyle court;
  final bool solid;

  @override
  Widget build(BuildContext context) => Container(
    width: 50,
    height: 76,
    margin: const EdgeInsets.symmetric(horizontal: 3),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: solid ? court.line : null,
      border: Border.all(color: court.line, width: 2.5),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(
      text,
      textScaler: TextScaler.noScaling,
      style: ArenaType.score(
        52,
      ).copyWith(color: solid ? court.paint : court.line),
    ),
  );
}
