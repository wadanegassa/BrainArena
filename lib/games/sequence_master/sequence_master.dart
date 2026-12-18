import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'sequence_engine.dart';

final sequenceMaster = GameDefinition(
  id: 'sequence',
  name: 'Sequence Master',
  category: GameCategory.numbers,
  skill: 'Pattern recognition',
  tagline: 'See the rule, say what comes next',
  rules: const [
    'Each row of numbers follows a rule. Work it out and pick the number '
        'that comes next.',
    'Ten rows, three misses. Quick answers score more, and you always see '
        'the rule afterwards.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Adding, taking away and doubling',
    Difficulty.medium: 'Gaps that grow, and times three',
    Difficulty.hard: 'Two-step rules, squares and sums',
    Difficulty.master: 'Two rows hidden in one',
  },
  court: CourtPaints.track(_art),
  build: SequenceScreen.new,
);

CourtArt _art(double s) {
  // Hurdles growing down the straight.
  final lines = <Path>[
    Path()
      ..moveTo(0, s * 0.8)
      ..lineTo(s, s * 0.8),
  ];
  const at = [0.12, 0.3, 0.52];
  const tall = [0.14, 0.24, 0.38];
  for (var i = 0; i < 3; i++) {
    final (x, h) = (at[i] * s, tall[i] * s);
    final w = h * 0.5;
    lines.add(
      Path()
        ..moveTo(x, s * 0.8)
        ..lineTo(x, s * 0.8 - h)
        ..lineTo(x + w, s * 0.8 - h)
        ..lineTo(x + w, s * 0.8)
        ..moveTo(x, s * 0.8 - h * 0.6)
        ..lineTo(x + w, s * 0.8 - h * 0.6),
    );
  }
  return CourtArt(lines: lines, ball: Offset(s * 0.87, s * 0.2));
}

class SequenceScreen extends StatefulWidget {
  const SequenceScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<SequenceScreen> createState() => _SequenceScreenState();
}

class _SequenceScreenState extends State<SequenceScreen> {
  late final SequenceGame _game = SequenceGame(
    widget.run.difficulty,
    widget.run.seed,
  );
  Duration _began = Duration.zero;
  bool _answered = false;
  int? _choice;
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

  void _answer(int? choice) {
    if (_answered) return;
    _timer?.cancel();
    final used = run.clock.elapsed - _began;
    final left = 1 - used.inMilliseconds / _game.limit.inMilliseconds;
    _game.answer(choice, left);
    final right = choice == _game.round.answer;
    right ? run.feel.right() : run.feel.wrong();
    setState(() {
      _answered = true;
      _choice = choice;
    });
    // Long enough to read the rule after a miss.
    _timer = run.clock.schedule(
      Duration(milliseconds: right ? 1300 : 2800),
      _next,
    );
  }

  void _next() {
    _timer?.cancel();
    if (_game.misses < SequenceGame.lives) _game.advance();
    if (_game.isOver) {
      run.finish(
        GameOutcome(
          won: _game.won,
          score: _game.score,
          performance: _game.performance,
          headline: !_game.won
              ? 'Out of misses'
              : _game.correct == SequenceGame.rounds
              ? 'Every rule read'
              : 'Good pattern sense',
          facts: [
            ('Right', '${_game.correct} of ${SequenceGame.rounds}'),
            ('Misses', '${_game.misses}'),
          ],
          metrics: {'correct': _game.correct},
        ),
      );
      return;
    }
    setState(_ask);
  }

  @override
  Widget build(BuildContext context) {
    final court = sequenceMaster.court;
    final round = _game.round;
    final number = ArenaType.score(44).copyWith(color: court.line);
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Row', '${_game.number}/${SequenceGame.rounds}'),
        Figure('Score', '${_game.score}'),
        Lives(left: SequenceGame.lives - _game.misses),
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
          child: SizedBox.expand(
            child: Padding(
              padding: const EdgeInsets.all(26),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320),
                          child: Semantics(
                            liveRegion: true,
                            label: '${round.shown.join(', ')}, then what?',
                            excludeSemantics: true,
                            child: Wrap(
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              spacing: 22,
                              runSpacing: 18,
                              children: [
                                for (final n in round.shown)
                                  Text('$n', style: number),
                                Container(
                                  constraints: const BoxConstraints(
                                    minWidth: 70,
                                    minHeight: 58,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: _answered ? court.line : null,
                                    border: Border.all(
                                      color: court.line,
                                      width: 2.5,
                                    ),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    _answered ? '${round.answer}' : '?',
                                    textAlign: TextAlign.center,
                                    style: number.copyWith(
                                      color: _answered
                                          ? court.surround
                                          : court.line,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Semantics(
                    liveRegion: true,
                    child: Text(
                      _answered
                          ? '${_choice == null ? "Time's up. " : ''}${round.rule}'
                          : 'What comes next?',
                      textAlign: TextAlign.center,
                      style: ArenaType.bodyStrong.copyWith(color: court.line),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      controls: Column(
        children: [
          for (var i = 0; i < 4; i += 2)
            Row(
              children: [
                for (final option in round.options.sublist(i, i + 2))
                  Expanded(
                    child: AnswerButton(
                      '$option',
                      verdict: !_answered
                          ? null
                          : option == round.answer
                          ? true
                          : option == _choice
                          ? false
                          : null,
                      onTap: _answered ? null : () => _answer(option),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
