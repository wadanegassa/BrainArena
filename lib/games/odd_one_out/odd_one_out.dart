import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'odd_engine.dart';

final oddOneOut = GameDefinition(
  id: 'odd',
  name: 'Odd One Out',
  category: GameCategory.words,
  skill: 'Word meaning',
  tagline: 'One word does not belong with the rest',
  rules: const [
    'All the words but one share a theme. Tap the one that does not.',
    'Twelve rounds, three misses. Quick answers score more, and you see the '
        'theme afterwards.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Four words, 15 seconds',
    Difficulty.medium: 'Five words, 12 seconds',
    Difficulty.hard: 'Six words, 9 seconds',
    Difficulty.master: 'Eight words, 7 seconds',
  },
  court: CourtPaints.carpet(_art),
  build: OddScreen.new,
);

CourtArt _art(double s) {
  Rect bar(int x, int y) => Rect.fromLTWH(
    s * (0.12 + x * 0.4),
    s * (0.2 + y * 0.22),
    s * 0.34,
    s * 0.14,
  );
  return CourtArt(
    lines: [
      for (var y = 0; y < 3; y++)
        for (var x = 0; x < 2; x++)
          if ((x, y) != (1, 1)) Path()..addRect(bar(x, y)),
    ],
    fills: [Path()..addRect(bar(1, 1))],
    ball: Offset(s * 0.69, s * 0.12),
  );
}

class OddScreen extends StatefulWidget {
  const OddScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<OddScreen> createState() => _OddScreenState();
}

class _OddScreenState extends State<OddScreen> {
  late final OddGame _game = OddGame(widget.run.difficulty, widget.run.seed);
  Duration _began = Duration.zero;
  bool _answered = false;
  String? _choice;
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

  void _answer(String? word) {
    if (_answered) return;
    _timer?.cancel();
    final used = run.clock.elapsed - _began;
    final right = _game.answer(
      word,
      1 - used.inMilliseconds / _game.limit.inMilliseconds,
    );
    right ? run.feel.right() : run.feel.wrong();
    setState(() {
      _answered = true;
      _choice = word;
    });
    _timer = run.clock.schedule(
      Duration(milliseconds: right ? 900 : 2200),
      _next,
    );
  }

  void _next() {
    if (_game.misses < OddGame.lives) _game.advance();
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
            : _game.correct == OddGame.rounds
            ? 'Never fooled'
            : 'Good ear for words',
        facts: [
          ('Right', '${_game.correct} of ${OddGame.rounds}'),
          ('Misses', '${_game.misses}'),
        ],
        metrics: {'correct': _game.correct},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final court = oddOneOut.court;
    final words = _game.round.words;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure(
          'Round',
          '${min(_game.number, OddGame.rounds)}/${OddGame.rounds}',
        ),
        Figure('Score', '${_game.score}'),
        Lives(left: OddGame.lives - _game.misses),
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
              padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
              child: Column(
                children: [
                  GameNote(
                    _answered
                        ? 'The rest: ${_game.round.theme}'
                        : 'Which one does not belong?',
                    color: court.line,
                  ),
                  const SizedBox(height: 12),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < words.length; i += 2)
                          Flexible(
                            child: Row(
                              children: [
                                for (final w in words.skip(i).take(2))
                                  Expanded(child: _word(w)),
                              ],
                            ),
                          ),
                      ],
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

  Widget _word(String word) {
    final court = oddOneOut.court;
    final c = context.arena;
    final odd = _answered && word == _game.round.odd;
    final wrong = _answered && word == _choice && !odd;
    return Padding(
      padding: const EdgeInsets.all(5),
      child: Pressable(
        label:
            '$word${odd
                ? ', the odd one'
                : wrong
                ? ', wrong'
                : ''}',
        onTap: _answered ? null : () => _answer(word),
        child: AnimatedContainer(
          duration: context.motion(160),
          constraints: const BoxConstraints(maxHeight: 84, minHeight: 36),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: odd
                ? c.ball
                : _answered
                ? court.surround
                : court.line,
            borderRadius: BorderRadius.circular(5),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (wrong)
                  Padding(
                    padding: const EdgeInsets.only(right: 4),
                    child: Icon(Icons.close_rounded, color: court.line),
                  ),
                Text(
                  // Themes are stored in capitals; sentence case reads faster.
                  word[0] + word.substring(1).toLowerCase(),
                  style: ArenaType.heading.copyWith(
                    fontSize: 20,
                    color: odd
                        ? ArenaColors.light.ink
                        : _answered
                        ? court.line
                        : court.surround,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
