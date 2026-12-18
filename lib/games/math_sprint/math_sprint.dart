import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import '../shell/keypad.dart';
import 'sprint_engine.dart';

final mathSprint = GameDefinition(
  id: 'sprint',
  name: 'Math Sprint',
  category: GameCategory.numbers,
  skill: 'Numbers',
  tagline: 'Sixty seconds of mental arithmetic',
  rules: const [
    'Fill the gap. Answers go in as soon as you have typed enough digits.',
    'Five right in a row doubles your points, and it keeps climbing to '
        'four times. The sums get harder as you go.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Adding and taking away. 12 right to win',
    Difficulty.medium: 'Times tables join in. 14 right to win',
    Difficulty.hard: 'Division and bigger numbers. 14 right to win',
    Difficulty.master: 'Two steps in one sum. 14 right to win',
  },
  court: CourtPaints.track(_art),
  build: SprintScreen.new,
);

CourtArt _art(double s) {
  // The bend of a running track, with its staggered starts.
  final lanes = <Path>[];
  for (var i = 0; i < 6; i++) {
    final r = s * (0.22 + i * 0.13);
    lanes.add(
      Path()
        ..moveTo(0, s * 0.94 - r)
        ..lineTo(s * 0.12, s * 0.94 - r)
        ..arcTo(
          Rect.fromCircle(center: Offset(s * 0.12, s * 0.94), radius: r),
          -pi / 2,
          pi / 2,
          false,
        )
        ..lineTo(s * 0.12 + r, s),
    );
  }
  Offset lane(double i, double angle) =>
      Offset(s * 0.12, s * 0.94) +
      Offset.fromDirection(angle, s * (0.22 + i * 0.13));
  return CourtArt(
    lines: [
      ...lanes,
      for (var i = 0; i < 5; i++)
        Path()
          ..moveTo(
            lane(i.toDouble(), -1.15 + i * 0.13).dx,
            lane(i.toDouble(), -1.15 + i * 0.13).dy,
          )
          ..lineTo(
            lane(i + 1, -1.15 + i * 0.13).dx,
            lane(i + 1, -1.15 + i * 0.13).dy,
          ),
    ],
    ball: lane(2.5, -0.62),
  );
}

class SprintScreen extends StatefulWidget {
  const SprintScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<SprintScreen> createState() => _SprintScreenState();
}

class _SprintScreenState extends State<SprintScreen> {
  late final SprintGame _game = SprintGame(
    widget.run.difficulty,
    widget.run.seed,
  );
  late final ClockTimer _bell;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    _bell = run.clock.schedule(SprintGame.length, _finish);
  }

  @override
  void dispose() {
    _bell.cancel();
    super.dispose();
  }

  void _press(int digit) {
    final result = _game.press(digit);
    setState(() {});
    switch (result) {
      case SprintResult.typing:
        run.feel.tap();
      case SprintResult.right:
        run.feel.right();
      case SprintResult.wrong:
        run.feel.wrong();
    }
  }

  void _finish() => run.finish(
    GameOutcome(
      won: _game.won,
      score: _game.score,
      performance: _game.performance,
      headline: _game.won ? 'Over the line' : 'Time',
      facts: [
        ('Right', '${_game.correct}'),
        ('Wrong', '${_game.wrong}'),
        ('Best run', '${_game.bestCombo}'),
      ],
      metrics: {'correct': _game.correct, 'combo': _game.bestCombo},
    ),
  );

  @override
  Widget build(BuildContext context) {
    final court = mathSprint.court;
    final sum = _game.sum;
    final style = ArenaType.digit(46, weight: 700).copyWith(color: court.line);
    final width = '${sum.answer}'.length;

    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Right', '${_game.correct}/${_game.target}'),
        Figure('Score', '${_game.score}'),
        ClockFigure('Time', run.clock, countdown: SprintGame.length),
      ],
      prompt: TimeLine(
        clock: run.clock,
        from: Duration.zero,
        length: SprintGame.length,
        color: court.accent(Theme.of(context).brightness),
      ),
      board: Shake(
        count: _game.wrong,
        child: Court(
          style: court.bare,
          child: SizedBox.expand(
            child: Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        child: Semantics(
                          liveRegion: true,
                          label: sum.spoken,
                          excludeSemantics: true,
                          child: Row(
                            children: [
                              if (sum.before.isNotEmpty)
                                Text('${sum.before} ', style: style),
                              _Gap(
                                typed: _game.typed,
                                width: width,
                                style: style,
                              ),
                              if (sum.after.isNotEmpty)
                                Text(' ${sum.after}', style: style),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(
                    _game.combo == 0
                        ? 'Points ×1'
                        : '${_game.combo} in a row, points ×${_game.multiplier}',
                    style: ArenaType.bodyStrong.copyWith(color: court.line),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      controls: Keypad(
        onDigit: _press,
        onBack: () => setState(_game.backspace),
        onSkip: () {
          run.feel.tap();
          setState(_game.skip);
        },
      ),
    );
  }
}

class _Gap extends StatelessWidget {
  const _Gap({required this.typed, required this.width, required this.style});

  final String typed;
  final int width;
  final TextStyle style;

  @override
  Widget build(BuildContext context) => Container(
    constraints: BoxConstraints(minWidth: 30.0 * width + 18, minHeight: 62),
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      border: Border.all(color: style.color!, width: 2.5),
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(typed, style: style),
  );
}
