import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'match_engine.dart';

final memoryMatch = GameDefinition(
  id: 'pairs',
  name: 'Memory Match',
  category: GameCategory.memory,
  skill: 'Concentration',
  tagline: 'Find the pairs before the turns run out',
  rules: const [
    'Turn over two cards. If they match they stay up; if not, remember '
        'what you saw.',
    'Pairs found in a row are worth more and more, and every turn left at '
        'the end counts too.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Six pairs, 15 turns',
    Difficulty.medium: 'Eight pairs, 20 turns',
    Difficulty.hard: 'Twelve pairs, 30 turns',
    Difficulty.master: 'Fifteen pairs, and missed cards trade places',
  },
  court: CourtPaints.gym(_art),
  build: MatchScreen.new,
);

CourtArt _art(double s) {
  Path card(double x, double y, {double turn = 0}) {
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: s * 0.2,
      height: s * 0.27,
    );
    return (Path()..addRect(rect)).transform(
      (Matrix4.translationValues(x * s, y * s, 0)..rotateZ(turn)).storage,
    );
  }

  return CourtArt(
    lines: [
      card(0.22, 0.3),
      card(0.78, 0.3),
      card(0.22, 0.7),
      card(0.5, 0.7, turn: 0.16),
      Path()..addOval(
        Rect.fromCircle(center: Offset(0.78 * s, 0.7 * s), radius: s * 0.045),
      ),
      card(0.78, 0.7),
    ],
    fills: [card(0.5, 0.3)],
    ball: Offset(0.5 * s, 0.7 * s),
  );
}

/// One per picture in [MatchGame.pictures]; the names are for screen readers.
const _pictures = <(IconData, String)>[
  (Icons.sports_soccer, 'football'),
  (Icons.sports_basketball, 'basketball'),
  (Icons.sports_football, 'rugby ball'),
  (Icons.sports_tennis, 'racket'),
  (Icons.emoji_events, 'trophy'),
  (Icons.timer_outlined, 'stopwatch'),
  (Icons.sports_mma, 'boxing glove'),
  (Icons.golf_course, 'golf flag'),
  (Icons.sailing, 'sailing boat'),
  (Icons.directions_bike, 'bicycle'),
  (Icons.kayaking, 'kayak'),
  (Icons.sports_motorsports, 'helmet'),
  (Icons.sports_esports, 'controller'),
  (Icons.pool, 'swimmer'),
  (Icons.skateboarding, 'skateboard'),
  (Icons.sports_cricket, 'cricket bat'),
  (Icons.downhill_skiing, 'skier'),
  (Icons.military_tech, 'medal'),
];

class MatchScreen extends StatefulWidget {
  const MatchScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<MatchScreen> createState() => _MatchScreenState();
}

class _MatchScreenState extends State<MatchScreen> {
  late final MatchGame _game = MatchGame(
    widget.run.difficulty,
    widget.run.seed,
  );
  ClockTimer? _timer;
  bool _ending = false;

  GameRun get run => widget.run;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _tap(int card) {
    if (_ending) return;
    // A quick player need not wait for a miss to turn back.
    if (_game.up.length == 2) _cover();
    final result = _game.flip(card);
    switch (result) {
      case Flip.ignored:
        return;
      case Flip.first:
        run.feel.tap();
      case Flip.match:
        run.feel.right();
      case Flip.miss:
        run.feel.bounce();
        _timer = run.clock.schedule(const Duration(milliseconds: 1100), _cover);
    }
    setState(() {});
    if (_game.isOver) _end();
  }

  void _cover() {
    _timer?.cancel();
    setState(_game.cover);
    if (_game.isOver && !_ending) _end();
  }

  void _end() {
    _ending = true;
    _timer = run.clock.schedule(const Duration(milliseconds: 800), _finish);
  }

  void _finish() => run.finish(
    GameOutcome(
      won: _game.won,
      score: _game.score,
      performance: _game.performance,
      headline: !_game.won
          ? 'Out of turns'
          : _game.performance > 0.9
          ? 'Nothing forgotten'
          : 'Every pair found',
      facts: [
        ('Pairs', '${_game.found.length ~/ 2} of ${_game.pairs}'),
        ('Turns', '${_game.turns}'),
        ('Best run', '${_game.bestStreak}'),
      ],
      metrics: {'turns': _game.turns, 'streak': _game.bestStreak},
    ),
  );

  @override
  Widget build(BuildContext context) {
    final court = memoryMatch.court;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Pairs', '${_game.found.length ~/ 2}/${_game.pairs}'),
        Figure('Score', '${_game.score}'),
        Figure('Turns left', '${_game.left}'),
      ],
      board: AspectRatio(
        aspectRatio: _game.columns / _game.rows * 0.86,
        child: Court(
          style: court.bare,
          inset: 8,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: LayoutBuilder(
              builder: (context, box) {
                final w = box.maxWidth / _game.columns;
                final h = box.maxHeight / _game.rows;
                return Stack(
                  children: [
                    for (var i = 0; i < _game.cards.length; i++)
                      AnimatedPositioned(
                        key: ValueKey('card-$i'),
                        // The trade is the puzzle on Master, so it is shown
                        // even with animations off, only faster.
                        duration: Duration(
                          milliseconds: context.calm ? 1 : 420,
                        ),
                        curve: Curves.easeInOutCubic,
                        left: _game.places[i] % _game.columns * w,
                        top: _game.places[i] ~/ _game.columns * h,
                        width: w,
                        height: h,
                        child: _card(i, court),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(int i, CourtStyle court) {
    final found = _game.found.contains(i);
    final up = found || _game.up.contains(i);
    final (icon, name) = _pictures[_game.cards[i]];
    final place = _game.places[i];
    final where =
        'Row ${place ~/ _game.columns + 1}, column ${place % _game.columns + 1}';
    return Pressable(
      scale: 0.94,
      label: '$where, ${up ? name : 'face down'}${found ? ', found' : ''}',
      onTap: found || _ending ? null : () => _tap(i),
      child: TweenAnimationBuilder(
        tween: Tween(end: up ? 1.0 : 0.0),
        duration: context.motion(220),
        curve: Curves.easeInOut,
        builder: (context, t, _) {
          final face = t > 0.5;
          return Transform(
            alignment: Alignment.center,
            transform: Matrix4.identity()
              ..setEntry(3, 2, 0.0012)
              ..rotateY(pi * (face ? t - 1 : t)),
            child: Container(
              margin: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: face
                    ? (found ? court.line : const Color(0xFFFFFBF0))
                    : court.surround,
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: court.line, width: 1.5),
              ),
              alignment: Alignment.center,
              child: face
                  ? FractionallySizedBox(
                      widthFactor: 0.66,
                      heightFactor: 0.66,
                      child: FittedBox(
                        child: Icon(
                          icon,
                          color: found ? const Color(0xFFFFC62E) : court.line,
                        ),
                      ),
                    )
                  : FractionallySizedBox(
                      widthFactor: 0.28,
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: court.line, width: 1.5),
                          ),
                        ),
                      ),
                    ),
            ),
          );
        },
      ),
    );
  }
}
