import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/widgets.dart';
import '../../core/theme.dart';
import '../game_definition.dart';
import '../shell/cell_grid.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'light_engine.dart';

final lightDark = GameDefinition(
  id: 'light',
  name: 'Light and Dark',
  category: GameCategory.logic,
  skill: 'Deduction',
  tagline: 'Two colours in perfect balance',
  rules: const [
    'Fill the board with yellow and dark discs. Never put three of a colour '
        'side by side, across or down.',
    'Every row and column holds as many yellow discs as dark ones. Tap a '
        'square for yellow, again for dark, and again to clear it.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Six by six',
    Difficulty.medium: 'Eight by eight',
    Difficulty.hard: 'Eight by eight, with whole lines to think through',
    Difficulty.master: 'Ten by ten, with whole lines to think through',
  },
  court: CourtPaints.hard(_art),
  resumable: true,
  build: LightScreen.new,
);

CourtArt _art(double s) {
  Offset at(int x, int y) => Offset(s * (0.2 + x * 0.2), s * (0.2 + y * 0.2));
  Path disc(int x, int y) =>
      Path()..addOval(Rect.fromCircle(center: at(x, y), radius: s * 0.07));
  const solid = {(0, 0), (2, 0), (1, 1), (3, 1), (0, 2), (1, 3), (2, 3)};
  return CourtArt(
    lines: [
      for (var y = 0; y < 4; y++)
        for (var x = 0; x < 4; x++)
          if (!solid.contains((x, y)) && (x, y) != (3, 2)) disc(x, y),
    ],
    fills: [for (final (x, y) in solid) disc(x, y)],
    ball: at(3, 2),
  );
}

LightPuzzle _generate((Difficulty, int) r) => LightPuzzle.generate(r.$1, r.$2);

class LightScreen extends StatefulWidget {
  const LightScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<LightScreen> createState() => _LightScreenState();
}

class _LightScreenState extends State<LightScreen> {
  LightGame? _game;
  bool _ending = false;
  int? _hinted;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    if (run.restored case final state?) {
      _game = LightGame.fromJson(state);
    } else {
      _deal();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _deal() async {
    final puzzle = await compute(_generate, (run.difficulty, run.seed));
    if (mounted) setState(() => _game = LightGame(puzzle));
  }

  void _tap(int cell) {
    final game = _game!;
    if (_ending || !game.cycle(cell)) return;
    run.feel.tap();
    _hinted = null;
    _settle();
  }

  void _settle() {
    final game = _game!;
    setState(() {});
    if (!game.solved) {
      run.save(game.toJson());
      return;
    }
    _ending = true;
    final time = run.clock.elapsed;
    run.feel.right();
    _timer = run.clock.schedule(const Duration(milliseconds: 1000), () {
      final performance = game.performance(time, run.difficulty);
      final base = const [300, 800, 1400, 2300][run.difficulty.index];
      run.finish(
        GameOutcome(
          won: true,
          score: (base * performance).round(),
          performance: performance,
          headline: game.hints == 0 ? 'Perfect balance' : 'Balanced',
          facts: [('Time', formatClock(time)), ('Hints', '${game.hints}')],
          metrics: {'hints': game.hints},
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    final court = lightDark.court;
    final c = context.arena;
    final faults = game?.faults ?? const <int>{};
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('To fill', '${game?.left ?? 0}'),
        Figure('Hints', '${game?.hints ?? 0}'),
        ClockFigure('Time', run.clock),
      ],
      board: game == null
          ? const SettingBoard()
          : CellGrid(
              court: court,
              columns: game.side,
              rows: game.side,
              isButton: (i) => !game.isGiven(i),
              onTap: _tap,
              label: (i) =>
                  '${switch (game.cells[i]) {
                    1 => 'Yellow',
                    -1 => 'Dark',
                    _ => 'Empty',
                  }}, ${placeOf(i, game.side)}'
                  '${game.isGiven(i) ? ', fixed' : ''}'
                  '${faults.contains(i) ? ', breaks a rule' : ''}',
              cell: (i, side) => AnimatedContainer(
                duration: context.motion(140),
                margin: const EdgeInsets.all(1),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  // Given squares are sunk into the court.
                  color: faults.contains(i)
                      ? Color.lerp(court.paint, c.surface, 0.75)
                      : game.isGiven(i)
                      ? court.surround
                      : court.paint,
                  borderRadius: BorderRadius.circular(3),
                  border: _hinted == i
                      ? Border.all(color: court.line, width: 2.5)
                      : null,
                ),
                child: AnimatedScale(
                  scale: game.cells[i] == 0 ? 0 : 1,
                  duration: context.motion(140),
                  curve: Curves.easeOutBack,
                  child: Disc(side * 0.72, mine: game.cells[i] == 1),
                ),
              ),
            ),
      controls: Row(
        children: [
          GameTool(
            Icons.refresh_rounded,
            'Clear all',
            onTap: game == null || _ending || game.untouched
                ? null
                : () {
                    run.feel.tap();
                    game.clear();
                    _hinted = null;
                    _settle();
                  },
          ),
          GameTool(
            Icons.lightbulb_outline_rounded,
            'Hint',
            onTap: game == null || _ending
                ? null
                : () {
                    run.feel.right();
                    _hinted = game.hint();
                    _settle();
                  },
          ),
        ],
      ),
    );
  }
}
