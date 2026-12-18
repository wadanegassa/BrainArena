import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'rally_engine.dart';

final wordRally = GameDefinition(
  id: 'rally',
  name: 'Word Rally',
  category: GameCategory.words,
  skill: 'Word power',
  tagline: 'Unscramble it before the time is up',
  rules: const [
    'The letters are mixed up and the theme is your clue. Tap them in the '
        'right order to spell the word.',
    'Ten words. Running out of time or skipping costs a life, and you have '
        'three. Hints place a letter but halve the points.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Four and five letters',
    Difficulty.medium: 'Five and six letters',
    Difficulty.hard: 'Six and seven letters',
    Difficulty.master: 'Eight and nine letters',
  },
  court: CourtPaints.carpet(_art),
  build: RallyScreen.new,
);

CourtArt _art(double s) {
  Path tile(double x, double y, double turn) =>
      (Path()..addRect(
            Rect.fromCenter(
              center: Offset.zero,
              width: s * 0.17,
              height: s * 0.17,
            ),
          ))
          .transform(
            (Matrix4.translationValues(x * s, y * s, 0)..rotateZ(turn)).storage,
          );
  return CourtArt(
    lines: [
      tile(0.2, 0.28, -0.3),
      tile(0.45, 0.22, 0.2),
      tile(0.76, 0.32, 0.45),
      for (var i = 0; i < 4; i++)
        Path()
          ..moveTo(s * (0.12 + i * 0.2), s * 0.8)
          ..lineTo(s * (0.28 + i * 0.2), s * 0.8),
      tile(0.2, 0.69, 0),
    ],
    fills: [tile(0.6, 0.48, -0.15)],
    ball: Offset(s * 0.4, s * 0.69),
  );
}

class RallyScreen extends StatefulWidget {
  const RallyScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<RallyScreen> createState() => _RallyScreenState();
}

enum _Phase { spell, right, reveal }

class _RallyScreenState extends State<RallyScreen> {
  late final RallyGame _game = RallyGame(
    widget.run.difficulty,
    widget.run.seed,
  );
  Duration _began = Duration.zero;
  _Phase _phase = _Phase.spell;
  int _slips = 0;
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
    _phase = _Phase.spell;
    _bell = run.clock.schedule(_game.limit, _giveUp);
  }

  void _pick(int i) {
    if (_phase != _Phase.spell) return;
    final used = run.clock.elapsed - _began;
    final left = 1 - used.inMilliseconds / _game.limit.inMilliseconds;
    switch (_game.pick(i, left)) {
      case Spell.typing:
        run.feel.tap();
        setState(() {});
      case Spell.right:
        run.feel.right();
        _close(_Phase.right, 800);
      case Spell.wrong:
        run.feel.wrong();
        setState(() {
          _slips++;
          _game.clear();
        });
    }
  }

  void _giveUp() {
    if (_phase != _Phase.spell) return;
    run.feel.wrong();
    _game.giveUp();
    _close(_Phase.reveal, 2000);
  }

  void _close(_Phase phase, int ms) {
    _bell?.cancel();
    setState(() => _phase = phase);
    _timer = run.clock.schedule(Duration(milliseconds: ms), _next);
  }

  void _next() {
    if (_game.misses < RallyGame.lives) _game.advance();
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
            ? 'Lost for words'
            : _game.solved == RallyGame.rounds && _game.hints == 0
            ? 'Word perfect'
            : 'Well spelled',
        facts: [
          ('Solved', '${_game.solved} of ${RallyGame.rounds}'),
          ('Hints', '${_game.hints}'),
        ],
        metrics: {'words': _game.solved, 'hints': _game.hints},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final court = wordRally.court;
    final word = _game.current;
    final open = _phase == _Phase.spell;
    final shown = _phase == _Phase.reveal ? word.word : _game.typed;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure(
          'Word',
          '${min(_game.number, RallyGame.rounds)}/${RallyGame.rounds}',
        ),
        Figure('Score', '${_game.score}'),
        Lives(left: RallyGame.lives - _game.misses),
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
              padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 26),
              child: Column(
                children: [
                  Text(
                    word.theme,
                    textAlign: TextAlign.center,
                    style: ArenaType.heading.copyWith(color: court.line),
                  ),
                  Expanded(
                    child: Center(
                      child: Semantics(
                        liveRegion: true,
                        label: shown.isEmpty
                            ? '${word.word.length} letters'
                            : shown.split('').join(' '),
                        excludeSemantics: true,
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Row(
                            children: [
                              for (var i = 0; i < word.word.length; i++)
                                _Slot(
                                  i < shown.length ? shown[i] : '',
                                  court: court,
                                  solid: _phase == _Phase.right,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  Text(switch (_phase) {
                    _Phase.spell => '${word.word.length} letters',
                    _Phase.right => 'Got it',
                    _Phase.reveal => 'It was ${word.word}',
                  }, style: ArenaType.bodyStrong.copyWith(color: court.line)),
                ],
              ),
            ),
          ),
        ),
      ),
      controls: Column(
        children: [
          _keys(word),
          const SizedBox(height: 10),
          Row(
            children: [
              GameTool(
                Icons.backspace_outlined,
                'Delete',
                onTap: open && _game.picked.isNotEmpty
                    ? () {
                        run.feel.tap();
                        setState(_game.drop);
                      }
                    : null,
              ),
              GameTool(
                Icons.lightbulb_outline_rounded,
                'Hint',
                onTap: open && _game.picked.length < word.word.length - 1
                    ? () {
                        run.feel.tap();
                        setState(_game.hint);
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

  Widget _keys(RallyWord word) {
    final c = context.arena;
    final n = word.letters.length;
    final perRow = n <= 5 ? n : (n / 2).ceil();
    return Column(
      children: [
        for (var start = 0; start < n; start += perRow)
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = start; i < min(start + perRow, n); i++)
                Flexible(
                  child: Container(
                    constraints: const BoxConstraints(maxWidth: 78),
                    padding: const EdgeInsets.all(4),
                    child: Pressable(
                      key: ValueKey('letter-$i'),
                      label: _game.picked.contains(i)
                          ? '${word.letters[i]}, used'
                          : word.letters[i],
                      scale: 0.92,
                      onTap: _phase == _Phase.spell && !_game.picked.contains(i)
                          ? () => _pick(i)
                          : null,
                      child: AnimatedOpacity(
                        duration: context.motion(120),
                        opacity: _game.picked.contains(i) ? 0.25 : 1,
                        child: Container(
                          height: 62,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: c.surface,
                            borderRadius: BorderRadius.circular(31),
                          ),
                          child: Text(
                            word.letters[i],
                            style: ArenaType.digit(28, weight: 720),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
      ],
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot(this.letter, {required this.court, required this.solid});
  final String letter;
  final CourtStyle court;
  final bool solid;

  @override
  Widget build(BuildContext context) => Container(
    width: 46,
    height: 60,
    margin: const EdgeInsets.symmetric(horizontal: 3),
    alignment: Alignment.center,
    decoration: BoxDecoration(
      color: solid ? court.line : null,
      border: solid
          ? null
          : Border(bottom: BorderSide(color: court.line, width: 3)),
    ),
    child: Text(
      letter,
      textScaler: TextScaler.noScaling,
      style: ArenaType.digit(
        36,
        weight: 760,
      ).copyWith(color: solid ? court.surround : court.line),
    ),
  );
}
