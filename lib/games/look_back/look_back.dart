import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../game_definition.dart';
import '../shell/cell_grid.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'back_engine.dart';

final lookBack = GameDefinition(
  id: 'back',
  name: 'Look Back',
  category: GameCategory.memory,
  skill: 'Working memory',
  tagline: 'Was it there two turns ago?',
  rules: const [
    'A ball appears in one square after another. Say whether it is in the '
        'same square as it was a set number of turns earlier.',
    'The board tells you how far to look back. Running out of time counts as '
        'a miss, and three misses end the game.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Compare with the turn before',
    Difficulty.medium: 'Compare with two turns ago',
    Difficulty.hard: 'Two turns ago, faster and trickier',
    Difficulty.master: 'Three turns ago',
  },
  court: CourtPaints.gym(_art),
  build: BackScreen.new,
);

CourtArt _art(double s) {
  Rect card(int i) => Rect.fromLTWH(
    s * (0.16 + i * 0.17),
    s * (0.2 + i * 0.13),
    s * 0.34,
    s * 0.34,
  );
  Path edge(Rect r) => Path()
    ..moveTo(r.left, r.bottom)
    ..lineTo(r.left, r.top)
    ..lineTo(r.right, r.top);
  return CourtArt(
    lines: [edge(card(0)), edge(card(1)), Path()..addRect(card(2))],
    ball: card(2).center,
  );
}

class BackScreen extends StatefulWidget {
  const BackScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<BackScreen> createState() => _BackScreenState();
}

class _BackScreenState extends State<BackScreen> {
  late final BackGame _game = BackGame(widget.run.difficulty, widget.run.seed);
  Duration _began = Duration.zero;

  /// Between turns the board is bare, so the same square twice still shows.
  bool _showing = false;
  bool? _verdict;
  bool? _choice;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  static const _numbers = ['one', 'two', 'three'];
  String get _span => _game.back == 1
      ? 'the turn before'
      : '${_numbers[_game.back - 1]} turns ago';

  @override
  void initState() {
    super.initState();
    _timer = run.clock.schedule(const Duration(milliseconds: 900), _show);
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _show() {
    run.feel.bounce();
    setState(() {
      _showing = true;
      _verdict = null;
      _choice = null;
      _began = run.clock.elapsed;
    });
    _timer = _game.asking
        ? run.clock.schedule(_game.limit, () => _answer(null))
        : run.clock.schedule(const Duration(milliseconds: 1300), _clear);
  }

  void _answer(bool? same) {
    if (!_showing || !_game.asking || _verdict != null) return;
    _timer?.cancel();
    final used = run.clock.elapsed - _began;
    final right = _game.answer(
      same,
      1 - used.inMilliseconds / _game.limit.inMilliseconds,
    );
    right ? run.feel.tap() : run.feel.wrong();
    setState(() {
      _verdict = right;
      _choice = same;
    });
    _timer = run.clock.schedule(
      Duration(milliseconds: right ? 450 : 1300),
      _clear,
    );
  }

  void _clear() {
    _game.advance();
    if (!_game.isOver) {
      setState(() => _showing = false);
      _timer = run.clock.schedule(const Duration(milliseconds: 260), _show);
      return;
    }
    run.finish(
      GameOutcome(
        won: _game.won,
        score: _game.score,
        performance: _game.performance,
        headline: !_game.won
            ? 'Lost the thread'
            : _game.misses == 0
            ? 'Never lost the thread'
            : 'Held on to it',
        facts: [
          ('Right', '${_game.correct} of ${_game.questions}'),
          ('Misses', '${_game.misses}'),
        ],
        metrics: {'correct': _game.correct, 'misses': _game.misses},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final court = lookBack.court;
    final c = context.arena;
    final judged = _verdict != null;
    final wrong = _verdict == false;
    // The result screen still paints this board for a moment after the last
    // turn, when there is no current square left to read.
    final ball = _showing && !_game.isOver ? _game.place : null;
    // After a miss, show where the ball had been.
    final was = wrong && !_game.isOver
        ? _game.places[_game.turn - _game.back]
        : null;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure(
          'Turn',
          '${_game.number.clamp(0, _game.questions)}/${_game.questions}',
        ),
        Figure('Score', '${_game.score}'),
        Lives(left: BackGame.lives - _game.misses),
      ],
      prompt: Column(
        children: [
          TimeLine(
            key: ValueKey(_game.turn),
            clock: run.clock,
            from: _began,
            length: _game.limit,
            color: court.accent(Theme.of(context).brightness),
            active: _showing && _game.asking && !judged,
          ),
          const SizedBox(height: 14),
          GameNote(
            wrong && !_game.isOver
                ? _game.isSame
                      ? 'It was the same square'
                      : 'It was in the ringed square'
                : _game.turn < _game.back
                ? 'Remember this square'
                : 'Same square as $_span?',
          ),
        ],
      ),
      board: Shake(
        count: _game.misses,
        child: CellGrid(
          court: court,
          columns: 3,
          rows: 3,
          isButton: (_) => false,
          onTap: (_) {},
          label: (i) =>
              'Square ${i + 1}'
              '${i == ball ? ', ball' : ''}',
          cell: (i, side) => Container(
            margin: EdgeInsets.all(side * 0.04),
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: court.paint,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(color: court.line, width: was == i ? 5 : 2),
            ),
            child: i == ball
                ? Container(
                    width: side * 0.52,
                    height: side * 0.52,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.ball,
                      border: Border.all(
                        color: court.line,
                        width: max(3, side * 0.03),
                      ),
                    ),
                  )
                : null,
          ),
        ),
      ),
      controls: Opacity(
        opacity: _game.asking ? 1 : 0.4,
        child: Row(
          children: [
            for (final (text, same) in const [('Same', true), ('Other', false)])
              Expanded(
                child: AnswerButton(
                  text,
                  onTap: _showing && _game.asking && !judged
                      ? () => _answer(same)
                      : null,
                  verdict: judged && _choice == same ? _verdict : null,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
