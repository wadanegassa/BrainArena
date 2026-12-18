import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'slide_engine.dart';

final slidePuzzle = GameDefinition(
  id: 'slide',
  name: 'Slide Puzzle',
  category: GameCategory.space,
  skill: 'Planning ahead',
  tagline: 'Put the numbers back in order',
  rules: const [
    'Tap a tile in line with the gap and it slides across, pushing any tiles '
        'between them along too.',
    'Finish with the numbers in order from the top left and the gap in the '
        'last corner. Fewer moves and less time score more.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Three by three',
    Difficulty.medium: 'Four by four, the classic fifteen',
    Difficulty.hard: 'Five by five',
    Difficulty.master: 'Six by six',
  },
  court: CourtPaints.clay(_art),
  resumable: true,
  build: SlideScreen.new,
);

CourtArt _art(double s) {
  final t = s * 0.22;
  Path tile(double x, double y) => Path()
    ..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(
          s * 0.17 + t * x,
          s * 0.17 + t * y,
          t,
          t,
        ).deflate(s * 0.012),
        Radius.circular(s * 0.02),
      ),
    );
  return CourtArt(
    lines: [
      for (final (x, y) in const [
        (0.0, 0.0), (1.0, 0.0), (2.0, 0.0), (0.0, 1.0), //
        (2.0, 1.0), (0.0, 2.0), (1.0, 2.0), (2.0, 2.0),
      ])
        tile(x, y),
    ],
    ball: Offset(s * 0.17 + t * 1.5, s * 0.17 + t * 1.5),
  );
}

class SlideScreen extends StatefulWidget {
  const SlideScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<SlideScreen> createState() => _SlideScreenState();
}

class _SlideScreenState extends State<SlideScreen> {
  late final SlideGame _game = switch (widget.run.restored) {
    final state? => SlideGame.fromJson(state),
    null => SlideGame(widget.run.difficulty, widget.run.seed),
  };
  bool _ending = false;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _push(int place) {
    if (_ending || !_game.push(place)) return;
    run.feel.tap();
    setState(() {});
    if (!_game.solved) {
      run.save(_game.toJson());
      return;
    }
    _ending = true;
    final time = run.clock.elapsed;
    run.feel.right();
    _timer = run.clock.schedule(const Duration(milliseconds: 900), () {
      final performance = _game.performance(time, run.difficulty);
      final base = const [300, 900, 1700, 2600][run.difficulty.index];
      run.finish(
        GameOutcome(
          won: true,
          score: (base * performance).round(),
          performance: performance,
          headline: performance > 0.95 ? 'Smooth as glass' : 'All in order',
          facts: [
            ('Time', formatClock(time)),
            ('Moves', formatNumber(_game.moves)),
          ],
          metrics: {'moves': _game.moves},
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final court = slidePuzzle.court;
    final n = _game.side;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Moves', formatNumber(_game.moves)),
        ClockFigure('Time', run.clock),
      ],
      board: AspectRatio(
        aspectRatio: 1,
        child: Court(
          style: court.bare,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: LayoutBuilder(
              builder: (context, box) {
                final t = box.maxWidth / n;
                return Stack(
                  children: [
                    for (final (place, tile) in _game.tiles.indexed)
                      if (tile != 0)
                        AnimatedPositioned(
                          key: ValueKey('slide-$tile'),
                          duration: context.motion(130),
                          curve: Curves.easeOut,
                          left: place % n * t,
                          top: place ~/ n * t,
                          width: t,
                          height: t,
                          child: Pressable(
                            label:
                                '$tile, row ${place ~/ n + 1}, '
                                'column ${place % n + 1}',
                            onTap: () => _push(place),
                            child: AnimatedContainer(
                              duration: context.motion(200),
                              margin: EdgeInsets.all(t * 0.025 + 0.5),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: _ending
                                    ? c.ball
                                    : _game.isHome(place)
                                    ? court.line
                                    : const Color(0xFFF6DDD3),
                                borderRadius: BorderRadius.circular(5),
                              ),
                              child: Text(
                                '$tile',
                                textScaler: TextScaler.noScaling,
                                style: ArenaType.score(t * 0.5).copyWith(
                                  color: _ending
                                      ? ArenaColors.light.ink
                                      : court.surround,
                                ),
                              ),
                            ),
                          ),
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
}
