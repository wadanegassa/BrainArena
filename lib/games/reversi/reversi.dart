import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../game_definition.dart';
import '../shell/cell_grid.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'reversi_engine.dart';

final reversi = GameDefinition(
  id: 'reversi',
  name: 'Reversi',
  category: GameCategory.strategy,
  skill: 'Board control',
  tagline: 'Trap their discs to turn them yours',
  rules: const [
    'You play yellow and go first. Place a disc so that a line of theirs is '
        'caught between two of yours, and the whole line turns yellow. '
        'Small dots show where you can play.',
    'If you cannot move, your turn passes. Most discs at the end wins. '
        'Corners can never be turned back, so they are worth a fight.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'A greedy beginner',
    Difficulty.medium: 'Knows what corners are worth',
    Difficulty.hard: 'Thinks three moves ahead',
    Difficulty.master: 'Thinks four moves ahead',
  },
  court: CourtPaints.grass(_art),
  resumable: true,
  build: ReversiScreen.new,
);

CourtArt _art(double s) {
  final t = s * 0.19;
  final o = s * 0.12;
  Offset at(int x, int y) => Offset(o + t * (x + 0.5), o + t * (y + 0.5));
  Path disc(int x, int y) =>
      Path()..addOval(Rect.fromCircle(center: at(x, y), radius: s * 0.066));
  return CourtArt(
    lines: [
      for (var i = 0; i <= 4; i++) ...[
        Path()
          ..moveTo(o, o + t * i)
          ..lineTo(o + t * 4, o + t * i),
        Path()
          ..moveTo(o + t * i, o)
          ..lineTo(o + t * i, o + t * 4),
      ],
      disc(1, 2),
      disc(2, 1),
    ],
    fills: [disc(1, 1), disc(2, 2)],
    ball: at(3, 1),
  );
}

class ReversiScreen extends StatefulWidget {
  const ReversiScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<ReversiScreen> createState() => _ReversiScreenState();
}

class _ReversiScreenState extends State<ReversiScreen> {
  late final ReversiGame _game = switch (widget.run.restored) {
    final state? => ReversiGame(
      (state['moves'] as List).cast<int>().toList(),
      state['takeBacks'] as int,
    ),
    null => ReversiGame(),
  };
  bool _ending = false;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    if (!_game.yourTurn && !_game.isOver) _reply();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _tap(int cell) {
    if (_ending || !_game.yourTurn || !_game.play(cell)) return;
    run.feel.bounce();
    _settle();
  }

  Future<void> _reply() async {
    final asked = run.clock.elapsed;
    final at = await compute(reversiReply, (
      List.of(_game.board.cells),
      run.difficulty,
      run.seed,
    ));
    if (!mounted) return;
    // Time to see your own discs turn first.
    final left =
        const Duration(milliseconds: 750) - (run.clock.elapsed - asked);
    _timer = run.clock.schedule(left.isNegative ? Duration.zero : left, () {
      _game.play(at);
      run.feel.tap();
      _settle();
    });
  }

  void _settle() {
    setState(() {});
    if (!_game.isOver) {
      run.save(_game.toJson());
      if (!_game.yourTurn) _reply();
      return;
    }
    _ending = true;
    final draw = _game.mine == _game.theirs;
    if (!draw) _game.won ? run.feel.right() : run.feel.wrong();
    _timer = run.clock.schedule(
      const Duration(milliseconds: 1800),
      () => run.finish(
        GameOutcome(
          won: _game.won,
          score:
              (const [400, 900, 1600, 2400][run.difficulty.index] *
                      _game.performance)
                  .round(),
          performance: _game.performance,
          headline: draw
              ? 'A draw'
              : !_game.won
              ? 'Outflanked'
              : _game.mine >= 45
              ? 'The board is yours'
              : 'You win',
          facts: [
            ('You', '${_game.mine}'),
            ('Them', '${_game.theirs}'),
            ('Taken back', '${2 - _game.takeBacks}'),
          ],
          metrics: {'discs': _game.mine},
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final court = reversi.court;
    final cells = _game.board.cells;
    final moves = _game.yourTurn ? _game.board.moves(1).toSet() : const <int>{};
    final last = _game.moves.lastOrNull;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('You', '${_game.mine}'),
        Figure('Them', '${_game.theirs}'),
        ClockFigure('Time', run.clock),
      ],
      prompt: GameNote(
        _game.isOver
            ? _game.won
                  ? 'You win'
                  : _game.mine == _game.theirs
                  ? 'A draw'
                  : 'They win'
            : _game.yourTurn
            ? _game.passed == -1
                  ? 'They cannot move. Yours again'
                  : 'Your move'
            : _game.passed == 1
            ? 'You cannot move, so they go again'
            : 'Thinking',
      ),
      board: CellGrid(
        court: court,
        columns: 8,
        rows: 8,
        onTap: _tap,
        isButton: moves.contains,
        label: (i) =>
            '${placeOf(i, 8)}, ${switch (cells[i]) {
              1 => 'yours',
              -1 => 'theirs',
              _ => moves.contains(i) ? 'you can play here' : 'empty',
            }}',
        cell: (i, side) => Container(
          margin: const EdgeInsets.all(0.75),
          color: court.paint,
          child: cells[i] != 0
              ? Disc(side * 0.78, mine: cells[i] > 0, marked: i == last)
              : moves.contains(i)
              ? Center(
                  child: Container(
                    width: side * 0.24,
                    height: side * 0.24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: court.line.withValues(alpha: 0.75),
                    ),
                  ),
                )
              : null,
        ),
      ),
      controls: Row(
        children: [
          GameTool(
            Icons.undo_rounded,
            'Take back, ${_game.takeBacks}',
            onTap: !_ending && _game.canTakeBack
                ? () {
                    run.feel.tap();
                    _game.takeBack();
                    _settle();
                  }
                : null,
          ),
        ],
      ),
    );
  }
}
