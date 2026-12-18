import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../game_definition.dart';
import '../shell/cell_grid.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'four_engine.dart';

final fourInARow = GameDefinition(
  id: 'four',
  name: 'Four in a Row',
  category: GameCategory.strategy,
  skill: 'Thinking ahead',
  tagline: 'Line up four before your opponent does',
  rules: const [
    'You play yellow and go first. Tap a column to drop a disc; it falls to '
        'the lowest free place.',
    'Four in a line wins, in any direction. You may take back two moves in a '
        'game, and winning in fewer moves scores more.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'An opponent who daydreams',
    Difficulty.medium: 'Sees your next move',
    Difficulty.hard: 'Looks five moves ahead',
    Difficulty.master: 'Looks seven moves ahead',
  },
  court: CourtPaints.grass(_art),
  resumable: true,
  build: FourScreen.new,
);

CourtArt _art(double s) {
  Offset at(int x, int y) => Offset(s * (0.2 + x * 0.2), s * (0.2 + y * 0.2));
  Path disc(Offset c) =>
      Path()..addOval(Rect.fromCircle(center: c, radius: s * 0.075));
  return CourtArt(
    lines: [
      for (var y = 0; y < 4; y++)
        for (var x = 0; x < 4; x++) disc(at(x, y)),
    ],
    fills: [disc(at(0, 3)), disc(at(1, 2)), disc(at(2, 1))],
    ball: at(3, 0),
  );
}

class FourScreen extends StatefulWidget {
  const FourScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<FourScreen> createState() => _FourScreenState();
}

class _FourScreenState extends State<FourScreen> {
  late final FourGame _game = switch (widget.run.restored) {
    final state? => FourGame(
      (state['moves'] as List).cast<int>().toList(),
      state['takeBacks'] as int,
    ),
    null => FourGame(),
  };
  bool _ending = false;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    if (!_game.yourTurn) _reply();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _tap(int cell) {
    if (_ending || !_game.yourTurn) return;
    if (!_game.play(cell % FourBoard.columns)) return;
    run.feel.bounce();
    _settle();
    if (!_ending) _reply();
  }

  Future<void> _reply() async {
    final asked = run.clock.elapsed;
    final column = await compute(fourReply, (
      List.of(_game.moves),
      run.difficulty,
      run.seed,
    ));
    if (!mounted) return;
    // An instant answer feels like a slap.
    final left =
        const Duration(milliseconds: 550) - (run.clock.elapsed - asked);
    _timer = run.clock.schedule(left.isNegative ? Duration.zero : left, () {
      _game.play(column);
      run.feel.tap();
      _settle();
    });
  }

  void _settle() {
    setState(() {});
    if (!_game.isOver) {
      run.save(_game.toJson());
      return;
    }
    _ending = true;
    if (_game.winner != 0) {
      _game.winner > 0 ? run.feel.right() : run.feel.wrong();
    }
    _timer = run.clock.schedule(
      const Duration(milliseconds: 1600),
      () => run.finish(
        GameOutcome(
          won: _game.winner > 0,
          score:
              (const [300, 700, 1300, 2200][run.difficulty.index] *
                      _game.performance)
                  .round(),
          performance: _game.performance,
          headline: switch (_game.winner) {
            > 0 => 'Four in a row',
            < 0 => 'They got four',
            _ => 'A draw',
          },
          facts: [
            ('Your moves', '${(_game.moves.length + 1) ~/ 2}'),
            ('Taken back', '${2 - _game.takeBacks}'),
          ],
          metrics: {'moves': _game.moves.length},
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final court = fourInARow.court;
    final cells = _game.board.cells;
    final line = _game.line ?? const <int>[];
    final last = _game.last;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Discs', '${_game.moves.length}'),
        ClockFigure('Time', run.clock),
      ],
      prompt: GameNote(
        _game.winner > 0
            ? 'You win'
            : _game.winner < 0
            ? 'They win'
            : _game.isOver
            ? 'Board full'
            : _game.yourTurn
            ? 'Your move'
            : 'Thinking',
      ),
      board: CellGrid(
        court: court,
        columns: FourBoard.columns,
        rows: FourBoard.rows,
        onTap: _tap,
        label: (i) =>
            '${placeOf(i, FourBoard.columns)}, ${switch (cells[i]) {
              1 => 'yours',
              -1 => 'theirs',
              _ => 'empty',
            }}',
        cell: (i, side) => ColoredBox(
          color: court.paint,
          child: cells[i] == 0
              ? Center(
                  child: Container(
                    width: side * 0.8,
                    height: side * 0.8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: court.surround,
                    ),
                  ),
                )
              : _Fall(
                  key: ValueKey('disc-$i-${cells[i]}'),
                  rows: i ~/ FourBoard.columns + 1,
                  // Only the newest disc falls; the rest are there already.
                  active: i == last,
                  side: side,
                  child: Disc(
                    side * 0.8,
                    mine: cells[i] > 0,
                    marked: line.contains(i) || line.isEmpty && i == last,
                  ),
                ),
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

/// Drops a disc in from above the board.
class _Fall extends StatelessWidget {
  const _Fall({
    super.key,
    required this.rows,
    required this.active,
    required this.side,
    required this.child,
  });

  final int rows;
  final bool active;
  final double side;
  final Widget child;

  @override
  Widget build(BuildContext context) => ClipRect(
    clipper: _Above(rows * side),
    child: TweenAnimationBuilder(
      tween: Tween(begin: active ? -rows * side : 0.0, end: 0.0),
      duration: context.motion(110 + rows * 45),
      curve: Curves.easeIn,
      builder: (_, y, child) =>
          Transform.translate(offset: Offset(0, y), child: child),
      child: child,
    ),
  );
}

/// Lets a falling disc show over the cells above, but not over the page.
class _Above extends CustomClipper<Rect> {
  _Above(this.height);
  final double height;

  @override
  Rect getClip(Size size) =>
      Rect.fromLTRB(0, size.height - height, size.width, size.height);

  @override
  bool shouldReclip(_Above old) => old.height != height;
}
