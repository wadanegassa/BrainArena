import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'recall_engine.dart';

final patternRecall = GameDefinition(
  id: 'recall',
  name: 'Pattern Recall',
  category: GameCategory.memory,
  skill: 'Memory',
  tagline: 'Hold the pattern, then rebuild it',
  rules: const [
    'Tiles light up for a moment. When they fade, tap the same ones '
        'in any order.',
    'Each success adds a tile and each miss takes one away. '
        'Ten rounds, three misses.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Four by four, starting with three tiles',
    Difficulty.medium: 'Five by five, starting with four tiles',
    Difficulty.hard: 'The court turns before you answer',
    Difficulty.master: 'Six by six, and it may turn right around',
  },
  court: CourtPaints.gym(_art),
  build: RecallScreen.new,
);

CourtArt _art(double s) {
  final m = s * 0.16;
  final t = (s - m * 2) / 4;
  Rect tile(int x, int y) =>
      Rect.fromLTWH(m + t * x, m + t * y, t, t).deflate(s * 0.014);
  const lit = {(1, 0), (2, 1), (0, 2), (3, 2)};
  const ball = (1, 3);
  return CourtArt(
    lines: [
      for (var y = 0; y < 4; y++)
        for (var x = 0; x < 4; x++)
          if (!lit.contains((x, y))) Path()..addRect(tile(x, y)),
    ],
    fills: [for (final (x, y) in lit) Path()..addRect(tile(x, y))],
    ball: tile(ball.$1, ball.$2).center,
  );
}

enum _Phase { ready, show, turn, recall, verdict }

class RecallScreen extends StatefulWidget {
  const RecallScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<RecallScreen> createState() => _RecallScreenState();
}

class _RecallScreenState extends State<RecallScreen> {
  late final RecallGame _game = RecallGame(
    widget.run.difficulty,
    widget.run.seed,
  );
  _Phase _phase = _Phase.ready;
  int? _wrong;
  double _turns = 0;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    _ready();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _after(int ms, VoidCallback next) => _timer = run.clock.schedule(
    Duration(milliseconds: ms),
    () => setState(next),
  );

  void _ready() {
    _phase = _Phase.ready;
    _wrong = null;
    _after(650, () {
      _phase = _Phase.show;
      run.feel.tap();
      _after(_game.round.showFor.inMilliseconds, () {
        if (_game.round.quarterTurns == 0) {
          _phase = _Phase.recall;
          return;
        }
        _phase = _Phase.turn;
        _turns += _game.round.quarterTurns / 4;
        _after(750, () => _phase = _Phase.recall);
      });
    });
  }

  void _tap(int cell) {
    if (_phase != _Phase.recall) return;
    final result = _game.tap(cell);
    switch (result) {
      case RecallTap.ignored:
        return;
      case RecallTap.hit:
        run.feel.tap();
        setState(() {});
      case RecallTap.complete:
        run.feel.right();
        setState(() => _phase = _Phase.verdict);
        _after(700, () => _next(success: true));
      case RecallTap.miss:
        run.feel.wrong();
        setState(() {
          _wrong = cell;
          _phase = _Phase.verdict;
        });
        _after(1500, () => _next(success: false));
    }
  }

  void _next({required bool success}) {
    if (!success && _game.misses >= RecallGame.lives) {
      _finish();
      return;
    }
    _game.advance(success: success);
    _game.isOver ? _finish() : _ready();
  }

  void _finish() => run.finish(
    GameOutcome(
      won: _game.won,
      score: _game.score,
      performance: _game.performance,
      headline: _game.recalled == RecallGame.rounds
          ? 'Total recall'
          : _game.won
          ? 'Sharp memory'
          : 'Out of misses',
      facts: [
        ('Rounds recalled', '${_game.recalled}'),
        ('Longest pattern', plural(_game.longest, 'tile')),
      ],
      metrics: {'tiles': _game.longest, 'recalled': _game.recalled},
    ),
  );

  String get _prompt => switch (_phase) {
    _Phase.ready => 'Ready',
    _Phase.show => 'Remember ${_game.round.tiles.length} tiles',
    _Phase.turn => 'Follow the turn',
    _Phase.recall => '${_game.round.tiles.length - _game.found.length} to find',
    _Phase.verdict => _wrong == null ? 'Got it' : 'Not that one',
  };

  @override
  Widget build(BuildContext context) {
    final court = patternRecall.court;
    final round = _game.round;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Round', '${_game.number}/${RecallGame.rounds}'),
        Figure('Score', '${_game.score}'),
        Lives(left: RecallGame.lives - _game.misses),
      ],
      prompt: Semantics(
        liveRegion: true,
        child: Text(_prompt, style: ArenaType.prompt),
      ),
      board: AspectRatio(
        aspectRatio: 1,
        child: AnimatedRotation(
          turns: _turns,
          // The turn is the puzzle, so it still happens with animations off.
          duration: Duration(milliseconds: context.calm ? 1 : 600),
          curve: Curves.easeInOutCubic,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: court.surround,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: CustomPaint(
                painter: _FloorPainter(court),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    children: [
                      for (var y = 0; y < round.grid; y++)
                        Expanded(
                          child: Row(
                            children: [
                              for (var x = 0; x < round.grid; x++)
                                Expanded(
                                  child: _tile(y * round.grid + x, court),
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
        ),
      ),
    );
  }

  Widget _tile(int i, CourtStyle court) {
    final round = _game.round;
    final inPattern = round.tiles.contains(i);
    final found = _game.found.contains(i);
    final lit =
        _phase == _Phase.show && inPattern ||
        (_phase == _Phase.recall || _phase == _Phase.verdict) && found;
    final missed = _phase == _Phase.verdict && inPattern && !found;
    final wrong = i == _wrong;
    final place = 'Row ${i ~/ round.grid + 1}, column ${i % round.grid + 1}';
    return Pressable(
      key: ValueKey('tile-$i'),
      scale: 0.92,
      label: lit ? '$place, lit' : place,
      onTap: _phase == _Phase.recall ? () => _tap(i) : null,
      child: AnimatedContainer(
        duration: context.motion(130),
        margin: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(3),
          color: lit
              ? court.line
              : wrong
              ? const Color(0xFFB3261E)
              : court.paint,
          border: Border.all(
            color: missed ? court.line : court.line.withValues(alpha: 0.55),
            width: missed ? 5 : 1.5,
          ),
        ),
        child: wrong
            ? const FittedBox(
                child: Padding(
                  padding: EdgeInsets.all(8),
                  child: Icon(Icons.close_rounded, color: Colors.white),
                ),
              )
            : const SizedBox.expand(),
      ),
    );
  }
}

/// The floor, with a notch on one edge so a turned court looks turned.
class _FloorPainter extends CustomPainter {
  _FloorPainter(this.court);
  final CourtStyle court;

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = court.line
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas
      ..drawRect(Offset.zero & size, Paint()..color = court.paint)
      ..drawRect((Offset.zero & size).deflate(1), line)
      ..drawRect(
        Rect.fromLTWH(size.width * 0.36, 0, size.width * 0.28, 9),
        Paint()..color = court.line,
      );
  }

  @override
  bool shouldRepaint(_FloorPainter old) => old.court != court;
}
