import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'vowel_engine.dart';

final vowelPlay = GameDefinition(
  id: 'vowels',
  name: 'Vowel Play',
  category: GameCategory.words,
  skill: 'Word recognition',
  tagline: 'Put the missing vowels back',
  rules: const [
    'Every vowel has fallen out of the word. Fill the gaps from left to '
        'right with A, E, I, O and U.',
    'The word is checked as soon as the last gap is filled. Ten words, three '
        'misses, and quick answers score more.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Short words, 20 seconds',
    Difficulty.medium: 'Five to seven letters, 16 seconds',
    Difficulty.hard: 'Six to nine letters, 14 seconds',
    Difficulty.master: 'Long words with no theme to help',
  },
  court: CourtPaints.carpet(_art),
  build: VowelScreen.new,
);

CourtArt _art(double s) {
  Rect box(int i) =>
      Rect.fromLTWH(s * (0.1 + i * 0.21), s * 0.4, s * 0.17, s * 0.22);
  return CourtArt(
    lines: [Path()..addRect(box(1)), Path()..addRect(box(3))],
    fills: [Path()..addRect(box(0)), Path()..addRect(box(2))],
    ball: box(1).center,
  );
}

class VowelScreen extends StatefulWidget {
  const VowelScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<VowelScreen> createState() => _VowelScreenState();
}

class _VowelScreenState extends State<VowelScreen> {
  late final VowelGame _game = VowelGame(
    widget.run.difficulty,
    widget.run.seed,
  );
  final FocusNode _focus = FocusNode();
  Duration _began = Duration.zero;
  bool? _verdict;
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
    _focus.dispose();
    super.dispose();
  }

  void _ask() {
    _began = run.clock.elapsed;
    _verdict = null;
    _timer = run.clock.schedule(_game.limit, _judge);
  }

  void _type(String vowel) {
    if (_verdict != null || _game.isFull) return;
    run.feel.tap();
    setState(() => _game.typed.add(vowel));
    if (_game.isFull) _judge();
  }

  void _delete() {
    if (_verdict != null || _game.typed.isEmpty) return;
    run.feel.tap();
    setState(_game.typed.removeLast);
  }

  void _judge() {
    _timer?.cancel();
    final used = run.clock.elapsed - _began;
    final right = _game.judge(
      1 - used.inMilliseconds / _game.limit.inMilliseconds,
    );
    right ? run.feel.right() : run.feel.wrong();
    setState(() => _verdict = right);
    _timer = run.clock.schedule(
      Duration(milliseconds: right ? 900 : 2200),
      _next,
    );
  }

  void _next() {
    if (_game.misses < VowelGame.lives) _game.advance();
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
            : _game.correct == VowelGame.rounds
            ? 'Word perfect'
            : 'Well spelled',
        facts: [
          ('Words', '${_game.correct} of ${VowelGame.rounds}'),
          ('Misses', '${_game.misses}'),
        ],
        metrics: {'words': _game.correct},
      ),
    );
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final letter = event.logicalKey.keyLabel.toUpperCase();
    if (event.logicalKey == LogicalKeyboardKey.backspace) {
      _delete();
    } else if (vowels.contains(letter)) {
      _type(letter);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final court = vowelPlay.court;
    final c = context.arena;
    final playing = _verdict == null;
    return Focus(
      focusNode: _focus,
      includeSemantics: false,
      autofocus: true,
      onKeyEvent: _onKey,
      child: GameScaffold(
        run: run,
        scoreboard: [
          Figure(
            'Word',
            '${min(_game.number, VowelGame.rounds)}/${VowelGame.rounds}',
          ),
          Figure('Score', '${_game.score}'),
          Lives(left: VowelGame.lives - _game.misses),
        ],
        prompt: TimeLine(
          key: ValueKey(_game.number),
          clock: run.clock,
          from: _began,
          length: _game.limit,
          color: court.accent(Theme.of(context).brightness),
          active: playing,
        ),
        board: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 420),
          child: Shake(
            count: _game.misses,
            child: Court(
              style: court.bare,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 24, 22, 22),
                child: Column(
                  children: [
                    GameNote(
                      _game.showsTheme || !playing
                          ? _game.theme
                          : 'Which word is it?',
                      color: court.line,
                    ),
                    Expanded(
                      child: Center(
                        child: FittedBox(fit: BoxFit.scaleDown, child: _word()),
                      ),
                    ),
                    Text(switch (_verdict) {
                      null => 'Every gap is a vowel',
                      true => 'Right',
                      false => 'This was the word',
                    }, style: ArenaType.bodyStrong.copyWith(color: court.line)),
                  ],
                ),
              ),
            ),
          ),
        ),
        controls: Row(
          children: [
            for (final v in vowels)
              Expanded(
                child: _key(
                  'key-$v',
                  Text(v, style: ArenaType.digit(28, weight: 720)),
                  playing ? () => _type(v) : null,
                ),
              ),
            Expanded(
              child: _key(
                'key-Delete',
                Icon(Icons.backspace_outlined, color: c.ink),
                playing && _game.typed.isNotEmpty ? _delete : null,
                label: 'Delete',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _key(String key, Widget child, VoidCallback? onTap, {String? label}) =>
      Padding(
        key: ValueKey(key),
        padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 4),
        child: Pressable(
          onTap: onTap,
          label: label,
          scale: 0.92,
          child: Opacity(
            opacity: onTap == null ? 0.45 : 1,
            child: Container(
              height: 64,
              alignment: Alignment.center,
              decoration: ShapeDecoration(
                color: label == null
                    ? context.arena.surface
                    : context.arena.raised,
                shape: const StadiumBorder(),
              ),
              child: child,
            ),
          ),
        ),
      );

  Widget _word() {
    final court = vowelPlay.court;
    final word = _game.word;
    final gaps = _game.gaps;
    final judged = _verdict != null;
    return Semantics(
      liveRegion: true,
      label: judged
          ? word
          : [
              for (var i = 0; i < word.length; i++)
                switch (gaps.indexOf(i)) {
                  -1 => word[i],
                  final g when g < _game.typed.length => _game.typed[g],
                  _ => 'gap',
                },
            ].join(', '),
      excludeSemantics: true,
      child: Row(
        children: [
          for (var i = 0; i < word.length; i++)
            switch (gaps.indexOf(i)) {
              -1 => SizedBox(
                width: 44,
                child: Text(
                  word[i],
                  textAlign: TextAlign.center,
                  style: ArenaType.digit(
                    44,
                    weight: 760,
                  ).copyWith(color: court.line),
                ),
              ),
              final g => _gap(
                // The answer replaces a miss.
                judged
                    ? word[i]
                    : g < _game.typed.length
                    ? _game.typed[g]
                    : '',
                next: !judged && g == _game.typed.length,
              ),
            },
        ],
      ),
    );
  }

  Widget _gap(String letter, {required bool next}) {
    final court = vowelPlay.court;
    final c = context.arena;
    return AnimatedContainer(
      duration: context.motion(140),
      width: 44,
      height: 60,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: _verdict == true
            ? c.ball
            : letter.isEmpty
            ? court.surround
            : court.line,
        borderRadius: BorderRadius.circular(4),
        border: Border.all(
          color: next ? c.ball : court.line.withValues(alpha: 0.5),
          width: next ? 3 : 1.5,
        ),
      ),
      child: Text(
        letter,
        style: ArenaType.digit(40, weight: 760).copyWith(
          color: _verdict == true ? ArenaColors.light.ink : court.surround,
        ),
      ),
    );
  }
}
