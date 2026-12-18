import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'clash_engine.dart';

final colourClash = GameDefinition(
  id: 'clash',
  name: 'Colour Clash',
  category: GameCategory.focus,
  skill: 'Self-control',
  tagline: 'Say the ink, not the word',
  rules: const [
    'The word names one colour and is printed in another. Answer with the '
        'colour of the ink. On harder levels, watch for when it asks for the '
        'word instead.',
    'You have 45 seconds. Six right in a row raise the points, and a wrong '
        'answer takes one off your count.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Some words match their ink',
    Difficulty.medium: 'They never match',
    Difficulty.hard: 'The question changes every five cards',
    Difficulty.master: 'The question can change at any card',
  },
  court: CourtPaints.squash(_art),
  build: ClashScreen.new,
);

CourtArt _art(double s) {
  final a = Rect.fromCircle(center: Offset(s * 0.4, s * 0.5), radius: s * 0.25);
  final b = Rect.fromCircle(
    center: Offset(s * 0.62, s * 0.5),
    radius: s * 0.25,
  );
  return CourtArt(
    lines: [Path()..addOval(a), Path()..addOval(b)],
    fills: [
      Path.combine(
        PathOperation.intersect,
        Path()..addOval(a.deflate(s * 0.02)),
        Path()..addOval(b.deflate(s * 0.02)),
      ),
    ],
    ball: Offset(s * 0.51, s * 0.5),
  );
}

/// Different in lightness too, for players who confuse red and green.
extension on Hue {
  Color get ink => switch (this) {
    Hue.red => const Color(0xFFB3121D),
    Hue.blue => const Color(0xFF2456D6),
    Hue.green => const Color(0xFF2FA457),
    Hue.yellow => const Color(0xFFEBAA00),
  };
  String get label => name[0].toUpperCase() + name.substring(1);
}

class ClashScreen extends StatefulWidget {
  const ClashScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<ClashScreen> createState() => _ClashScreenState();
}

class _ClashScreenState extends State<ClashScreen> {
  late final ClashGame _game = ClashGame(
    widget.run.difficulty,
    widget.run.seed,
  );
  late final ClockTimer _bell;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    _bell = run.clock.schedule(ClashGame.length, _finish);
  }

  @override
  void dispose() {
    _bell.cancel();
    super.dispose();
  }

  void _answer(Hue hue) {
    setState(() => _game.answer(hue) ? run.feel.tap() : run.feel.wrong());
  }

  void _finish() => run.finish(
    GameOutcome(
      won: _game.won,
      score: _game.score,
      performance: _game.performance,
      headline: !_game.won
          ? 'Time'
          : _game.wrong == 0
          ? 'Perfectly clear'
          : 'Kept your head',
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
    final court = colourClash.court;
    final card = _game.card;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('To win', '${_game.correct - _game.wrong}/${_game.target}'),
        Figure('Score', '${_game.score}'),
        ClockFigure('Time', run.clock, countdown: ClashGame.length),
      ],
      board: Shake(
        count: _game.wrong,
        child: Court(
          style: court.bare,
          child: SizedBox.expand(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  // Inverted for the rarer question, so a change is noticed.
                  AnimatedContainer(
                    duration: context.motion(120),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 18,
                      vertical: 9,
                    ),
                    decoration: ShapeDecoration(
                      color: card.askInk ? court.surround : context.arena.ball,
                      shape: const StadiumBorder(),
                    ),
                    child: GameNote(
                      card.askInk
                          ? 'What colour is the ink?'
                          : 'What does it say?',
                      color: card.askInk ? court.line : ArenaColors.light.ink,
                    ),
                  ),
                  Expanded(
                    child: Center(
                      child: Container(
                        constraints: const BoxConstraints(
                          maxWidth: 340,
                          maxHeight: 190,
                        ),
                        margin: const EdgeInsets.symmetric(vertical: 14),
                        padding: const EdgeInsets.all(18),
                        width: double.infinity,
                        height: double.infinity,
                        color: Colors.white,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Semantics(
                            label:
                                'The word ${card.word.label} in '
                                '${card.ink.name} ink',
                            excludeSemantics: true,
                            child: Text(
                              card.word.label,
                              key: const ValueKey('card'),
                              style: ArenaType.display.copyWith(
                                fontSize: 66,
                                color: card.ink.ink,
                              ),
                            ),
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
      controls: Column(
        children: [
          for (final pair in const [
            [Hue.red, Hue.blue],
            [Hue.green, Hue.yellow],
          ])
            Row(
              children: [
                for (final hue in pair)
                  Expanded(
                    child: AnswerButton(
                      hue.label,
                      onTap: () => _answer(hue),
                      leading: Container(
                        width: 22,
                        height: 22,
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: hue.ink,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
