import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'five_engine.dart';

final fiveLetters = GameDefinition(
  id: 'five',
  name: 'Five Letters',
  category: GameCategory.words,
  skill: 'Word deduction',
  tagline: 'Find the hidden word, guess by guess',
  rules: const [
    'Guess a five-letter word. A yellow tile is the right letter in the '
        'right place, an outlined one is in the word but elsewhere, and a '
        'faded one is not in it.',
    'Any five letters count as a guess, so spell with care. Answers are '
        'always everyday words.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Seven guesses, and the first letter',
    Difficulty.medium: 'Six guesses',
    Difficulty.hard: 'Six guesses, and you must use what you find',
    Difficulty.master: 'Five guesses, and you must use what you find',
  },
  court: CourtPaints.carpet(_art),
  resumable: true,
  build: FiveScreen.new,
);

CourtArt _art(double s) {
  final t = s * 0.15;
  Rect tile(int x, int y) => Rect.fromLTWH(
    s * 0.125 + t * x,
    s * 0.2 + t * 1.15 * y,
    t,
    t,
  ).deflate(s * 0.012);
  const full = {(1, 1), (0, 2), (1, 2), (3, 2)};
  return CourtArt(
    lines: [
      for (var y = 0; y < 4; y++)
        for (var x = 0; x < 5; x++)
          if (!full.contains((x, y))) Path()..addRect(tile(x, y)),
    ],
    fills: [for (final (x, y) in full) Path()..addRect(tile(x, y))],
    ball: tile(4, 2).center,
  );
}

class FiveScreen extends StatefulWidget {
  const FiveScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<FiveScreen> createState() => _FiveScreenState();
}

class _FiveScreenState extends State<FiveScreen> {
  late final FiveGame _game = switch (widget.run.restored) {
    final state? => FiveGame.restore(
      widget.run.difficulty,
      widget.run.seed,
      state,
    ),
    null => FiveGame(widget.run.difficulty, widget.run.seed),
  };
  final FocusNode _focus = FocusNode();
  String _typed = '';
  String? _problem;
  int _slips = 0;
  bool _ending = false;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void dispose() {
    _timer?.cancel();
    _focus.dispose();
    super.dispose();
  }

  void _type(String letter) {
    if (_ending || _typed.length == 5) return;
    run.feel.tap();
    setState(() {
      _typed += letter;
      _problem = null;
    });
  }

  void _delete() {
    if (_ending || _typed.isEmpty) return;
    run.feel.tap();
    setState(() {
      _typed = _typed.substring(0, _typed.length - 1);
      _problem = null;
    });
  }

  void _enter() {
    if (_ending) return;
    if (_game.objection(_typed) case final why?) {
      run.feel.wrong();
      setState(() {
        _problem = why;
        _slips++;
      });
      return;
    }
    setState(() {
      _game.guesses.add(_typed);
      _typed = '';
    });
    if (!_game.isOver) {
      run.feel.bounce();
      run.save(_game.toJson());
      return;
    }
    _ending = true;
    _game.won ? run.feel.right() : run.feel.wrong();
    _timer = run.clock.schedule(
      Duration(milliseconds: _game.won ? 1500 : 2600),
      _finish,
    );
  }

  void _finish() {
    final n = _game.guesses.length;
    final base = const [300, 600, 900, 1300][run.difficulty.index];
    run.finish(
      GameOutcome(
        won: _game.won,
        score: (base * _game.performance).round(),
        performance: _game.performance,
        headline: !_game.won
            ? 'It was ${_game.answer}'
            : n <= 2
            ? 'Mind reader'
            : n <= 4
            ? 'Sharp guessing'
            : 'Got there',
        facts: [('Word', _game.answer), ('Guesses', '$n of ${_game.limit}')],
        metrics: {'guesses': _game.won ? n : 0},
      ),
    );
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    if (event.logicalKey == LogicalKeyboardKey.enter) {
      _enter();
    } else if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _delete();
    } else {
      final letter = event.logicalKey.keyLabel.toUpperCase();
      if (!RegExp(r'^[A-Z]$').hasMatch(letter)) return KeyEventResult.ignored;
      _type(letter);
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final rows = _game.limit;
    return Focus(
      focusNode: _focus,
      // The screen is not one big control; its parts speak for themselves.
      includeSemantics: false,
      autofocus: true,
      onKeyEvent: _onKey,
      child: GameScaffold(
        run: run,
        scoreboard: [
          Figure('Guess', '${_game.guesses.length}/$rows'),
          ClockFigure('Time', run.clock),
        ],
        prompt: GameNote(
          _problem ??
              (_ending
                  ? _game.won
                        ? 'That is the word'
                        : 'It was ${_game.answer}'
                  : _game.clue ?? 'Find the word'),
        ),
        board: AspectRatio(
          aspectRatio: 5 / rows,
          child: Court(
            style: fiveLetters.court.bare,
            inset: 6,
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Column(
                children: [
                  for (var y = 0; y < rows; y++)
                    Expanded(
                      child: y == _game.guesses.length
                          ? Shake(count: _slips, child: _row(y))
                          : _row(y),
                    ),
                ],
              ),
            ),
          ),
        ),
        controls: _keyboard(),
      ),
    );
  }

  Widget _row(int y) {
    final court = fiveLetters.court;
    final done = y < _game.guesses.length;
    final word = done
        ? _game.guesses[y]
        : y == _game.guesses.length
        ? _typed
        : '';
    final marks = done ? _game.judge(word) : null;
    return Semantics(
      liveRegion: done && y == _game.guesses.length - 1,
      label: [
        for (final (i, l) in word.split('').indexed)
          '$l${switch (marks?[i]) {
            Letter.right => ' right',
            Letter.present => ' elsewhere',
            Letter.absent => ' not in it',
            null => '',
          }}',
      ].join(', '),
      excludeSemantics: true,
      child: Row(
        children: [
          for (var x = 0; x < 5; x++)
            Expanded(
              child: AnimatedContainer(
                // The verdict runs along the row.
                duration: context.motion(done ? 180 + x * 130 : 0),
                margin: const EdgeInsets.all(2.5),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: switch (marks?[x]) {
                    Letter.right => context.arena.ball,
                    null => court.surround,
                    _ => court.paint,
                  },
                  borderRadius: BorderRadius.circular(4),
                  border: marks?[x] == Letter.present
                      ? Border.all(color: court.line, width: 3)
                      : x < word.length && !done
                      ? Border.all(color: court.line.withValues(alpha: 0.5))
                      : null,
                ),
                child: FittedBox(
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Text(
                      x < word.length ? word[x] : ' ',
                      textScaler: TextScaler.noScaling,
                      style: ArenaType.digit(30, weight: 780).copyWith(
                        color: switch (marks?[x]) {
                          Letter.right => ArenaColors.light.ink,
                          Letter.absent => court.line.withValues(alpha: 0.55),
                          _ => court.line,
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _keyboard() {
    final c = context.arena;
    final known = _game.known;
    Widget key(
      Widget child,
      VoidCallback onTap, {
      required String label,
      int flex = 2,
      Color? fill,
      BoxBorder? border,
    }) => Expanded(
      flex: flex,
      child: Pressable(
        key: ValueKey('key-$label'),
        label: label,
        scale: 0.92,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(2.5),
          child: Container(
            height: 46,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: fill ?? c.surface,
              borderRadius: BorderRadius.circular(23),
              border: border,
            ),
            child: child,
          ),
        ),
      ),
    );
    Widget letter(String l) {
      final mark = known[l];
      return key(
        Text(
          l,
          textScaler: TextScaler.noScaling,
          style: ArenaType.digit(19, weight: 680).copyWith(
            color: switch (mark) {
              Letter.right => ArenaColors.light.ink,
              Letter.absent => c.muted.withValues(alpha: 0.6),
              _ => c.ink,
            },
          ),
        ),
        () => _type(l),
        label: l,
        fill: switch (mark) {
          Letter.right => c.ball,
          Letter.absent => Colors.transparent,
          _ => c.surface,
        },
        border: mark == Letter.present
            ? Border.all(color: c.ink, width: 2.5)
            : null,
      );
    }

    return Column(
      children: [
        Row(children: [for (final l in 'QWERTYUIOP'.split('')) letter(l)]),
        Row(
          children: [
            const Spacer(),
            for (final l in 'ASDFGHJKL'.split('')) letter(l),
            const Spacer(),
          ],
        ),
        Row(
          children: [
            key(
              Icon(Icons.keyboard_return_rounded, size: 21, color: c.ground),
              _enter,
              label: 'Enter',
              flex: 3,
              fill: _typed.length == 5 ? c.ink : c.muted,
            ),
            for (final l in 'ZXCVBNM'.split('')) letter(l),
            key(
              Icon(Icons.backspace_outlined, size: 19, color: c.ink),
              _delete,
              label: 'Delete',
              flex: 3,
              fill: c.raised,
            ),
          ],
        ),
      ],
    );
  }
}
