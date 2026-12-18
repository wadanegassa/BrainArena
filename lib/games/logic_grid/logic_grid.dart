import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'grid_engine.dart';

final logicGrid = GameDefinition(
  id: 'grid',
  name: 'Logic Grid',
  category: GameCategory.logic,
  skill: 'Reasoning',
  tagline: 'A few clues, only one answer',
  rules: const [
    'Match everyone up using the clues. Tap a square once to rule a pair '
        'out, twice to confirm it.',
    'Tap a clue to cross it off when you have used it up. The game ends when '
        'every person is matched correctly.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Three people, with two straight answers',
    Difficulty.medium: 'Four people, one straight answer',
    Difficulty.hard: 'Four people, and nothing given away',
    Difficulty.master: 'Five people, and nothing given away',
  },
  court: CourtPaints.hard(_art),
  resumable: true,
  build: LogicGridScreen.new,
);

CourtArt _art(double s) {
  final m = s * 0.16;
  final t = (s - m * 2) / 6;
  Path line(double x1, double y1, double x2, double y2) => Path()
    ..moveTo(m + t * x1, m + t * y1)
    ..lineTo(m + t * x2, m + t * y2);
  Path cross(double x, double y) => Path()
    ..moveTo(m + t * (x + 0.25), m + t * (y + 0.25))
    ..lineTo(m + t * (x + 0.75), m + t * (y + 0.75))
    ..moveTo(m + t * (x + 0.75), m + t * (y + 0.25))
    ..lineTo(m + t * (x + 0.25), m + t * (y + 0.75));
  return CourtArt(
    lines: [
      for (var i = 0; i <= 6; i++) ...[
        line(0, i.toDouble(), i <= 3 ? 6 : 3, i.toDouble()),
        line(i.toDouble(), 0, i.toDouble(), i <= 3 ? 6 : 3),
      ],
      cross(0, 1),
      cross(2, 1),
      cross(1, 0),
      cross(1, 2),
      cross(4, 2),
      cross(0, 4),
    ],
    ball: Offset(m + t * 1.5, m + t * 1.5),
  );
}

LogicPuzzle _generate((Difficulty, int) request) =>
    LogicPuzzle.generate(request.$1, request.$2);

class LogicGridScreen extends StatefulWidget {
  const LogicGridScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<LogicGridScreen> createState() => _LogicGridScreenState();
}

class _LogicGridScreenState extends State<LogicGridScreen> {
  late final LogicGame _game;
  late final LogicPuzzle _puzzle;
  Pair? _hinted;
  String? _note;
  bool _ending = false;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    // Generated from the seed each time: a save only holds the marks.
    _puzzle = _generate((run.difficulty, run.seed));
    _game = switch (run.restored) {
      final state? => LogicGame.restore(_puzzle, state),
      null => LogicGame(_puzzle),
    };
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _tap(Pair p) {
    if (_ending) return;
    run.feel.tap();
    final wasFull = _game.isFull;
    setState(() {
      _game.cycle(p);
      _hinted = null;
      _note = null;
    });
    _settle(wasFull: wasFull);
  }

  void _hint() {
    final result = _game.hint();
    if (result == null) return;
    run.feel.right();
    setState(() {
      _hinted = result.$1;
      _note = result.$2
          ? 'That mark was wrong, so it has been taken off'
          : 'These two belong together';
    });
    _settle(wasFull: false);
  }

  void _settle({required bool wasFull}) {
    if (_game.isRight) {
      _ending = true;
      final time = run.clock.elapsed;
      _timer = run.clock.schedule(
        const Duration(milliseconds: 700),
        () => _finish(time),
      );
      return;
    }
    if (_game.isFull && !wasFull) {
      run.feel.wrong();
      setState(() {
        _game.checks++;
        _note = "Everyone is matched, but something doesn't fit";
      });
    }
    run.save(_game.toJson());
  }

  void _finish(Duration time) {
    final performance = _game.performance(time, run.difficulty);
    final base = const [400, 900, 1500, 2400][run.difficulty.index];
    run.finish(
      GameOutcome(
        won: true,
        score: (base * performance).round(),
        performance: performance,
        headline: _game.hints == 0 ? 'Case closed' : 'All matched',
        facts: [
          ('Time', formatClock(time)),
          ('Hints', '${_game.hints}'),
          ('Wrong tries', '${_game.checks}'),
        ],
        metrics: {'hints': _game.hints, 'checks': _game.checks},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    // Clues share the screen with the grid in proportion to its height.
    final room = (MediaQuery.sizeOf(context).height * 0.34).clamp(150.0, 330.0);
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Hints', '${_game.hints}'),
        ClockFigure('Time', run.clock),
      ],
      board: AspectRatio(
        aspectRatio: 1,
        child: _Grid(game: _game, hinted: _hinted, onTap: _tap),
      ),
      controls: SizedBox(
        height: room,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      _note ?? _puzzle.intro,
                      style: ArenaType.bodyStrong,
                    ),
                  ),
                ),
                RoundIconButton(
                  Icons.lightbulb_outline_rounded,
                  label: 'Hint',
                  background: c.raised,
                  onTap: _ending ? null : _hint,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  for (final (i, clue) in _puzzle.clues.indexed)
                    Pressable(
                      label:
                          '${clue.text}${_game.struck.contains(i) ? ' Crossed off.' : ''}',
                      onTap: () {
                        run.feel.tap();
                        setState(() {
                          if (!_game.struck.remove(i)) _game.struck.add(i);
                        });
                        run.save(_game.toJson());
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Text(
                          clue.text,
                          style: ArenaType.body.copyWith(
                            height: 1.3,
                            color: _game.struck.contains(i) ? c.muted : c.ink,
                            decoration: _game.struck.contains(i)
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// People down the side against both sets, with the two sets against each
/// other underneath.
class _Grid extends StatelessWidget {
  const _Grid({required this.game, required this.hinted, required this.onTap});

  final LogicGame game;
  final Pair? hinted;
  final ValueChanged<Pair> onTap;

  @override
  Widget build(BuildContext context) {
    final n = game.puzzle.size;
    return LayoutBuilder(
      builder: (context, box) {
        final side = box.biggest.shortestSide;
        final head = side * 0.2;
        const gap = 5.0;
        final cell = (side - head - gap * 2) / (n * 2);
        final block = cell * n;
        final muted = ArenaType.small.copyWith(
          height: 1,
          fontSize: (cell * 0.4).clamp(10.0, 14.0),
        );

        Widget label(String text, {required bool upright}) => SizedBox(
          width: upright ? cell : head,
          height: upright ? head : cell,
          child: Align(
            alignment: upright ? Alignment.bottomCenter : Alignment.centerRight,
            child: RotatedBox(
              quarterTurns: upright ? 3 : 0,
              child: Padding(
                padding: EdgeInsets.only(
                  left: upright ? 6 : 0,
                  right: upright ? 0 : 6,
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    text,
                    textScaler: TextScaler.noScaling,
                    style: muted,
                  ),
                ),
              ),
            ),
          ),
        );

        Widget at(int rowFacet, int columnFacet) => Container(
          width: block,
          height: block,
          foregroundDecoration: BoxDecoration(
            border: Border.all(
              color: logicGrid.court.accent(Theme.of(context).brightness),
              width: 2,
            ),
          ),
          color: context.arena.surface,
          child: Column(
            children: [
              for (var r = 0; r < n; r++)
                Expanded(
                  child: Row(
                    children: [
                      for (var k = 0; k < n; k++)
                        Expanded(
                          child: _cell(context, (
                            row: (facet: rowFacet, item: r),
                            column: (facet: columnFacet, item: k),
                          )),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );

        final facets = game.puzzle.facets;
        return Stack(
          children: [
            for (var i = 0; i < n; i++) ...[
              Positioned(
                left: head + gap + cell * i,
                top: 0,
                child: label(facets[1].$2[i], upright: true),
              ),
              Positioned(
                left: head + gap * 2 + block + cell * i,
                top: 0,
                child: label(facets[2].$2[i], upright: true),
              ),
              Positioned(
                left: 0,
                top: head + gap + cell * i,
                child: label(facets[0].$2[i], upright: false),
              ),
              Positioned(
                left: 0,
                top: head + gap * 2 + block + cell * i,
                child: label(facets[2].$2[i], upright: false),
              ),
            ],
            Positioned(left: head + gap, top: head + gap, child: at(0, 1)),
            Positioned(
              left: head + gap * 2 + block,
              top: head + gap,
              child: at(0, 2),
            ),
            Positioned(
              left: head + gap,
              top: head + gap * 2 + block,
              child: at(2, 1),
            ),
            // The spare corner says what the columns are.
            Positioned(
              left: head + gap * 2 + block + 14,
              top: head + gap * 2 + block + 14,
              width: block - 14,
              child: ExcludeSemantics(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.topLeft,
                  child: Text(
                    '${facets[1].$1} on the left,\n'
                    '${facets[2].$1.toLowerCase()} on the right\nand below',
                    textScaler: TextScaler.noScaling,
                    style: ArenaType.small.copyWith(color: context.arena.muted),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _cell(BuildContext context, Pair p) {
    final c = context.arena;
    final mark = game.at(p);
    final facets = game.puzzle.facets;
    String name(Thing t) => facets[t.facet].$2[t.item];
    return Semantics(
      button: true,
      excludeSemantics: true,
      label:
          '${name(p.row)} and ${name(p.column)}, '
          '${switch (mark) {
            GridMark.none => 'open',
            GridMark.no => 'ruled out',
            GridMark.yes => 'matched',
          }}',
      onTap: () => onTap(p),
      child: GestureDetector(
        key: ValueKey(p),
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(p),
        child: Container(
          decoration: BoxDecoration(
            color: p == hinted ? c.ball.withValues(alpha: 0.35) : null,
            border: Border.all(color: c.line, width: 0.5),
          ),
          child: CustomPaint(
            painter: _MarkPainter(
              mark,
              c.muted,
              logicGrid.court.accent(Theme.of(context).brightness),
            ),
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
  }
}

class _MarkPainter extends CustomPainter {
  _MarkPainter(this.mark, this.no, this.yes);
  final GridMark mark;
  final Color no;
  final Color yes;

  @override
  void paint(Canvas canvas, Size size) {
    final middle = size.center(Offset.zero);
    switch (mark) {
      case GridMark.none:
        break;
      case GridMark.no:
        final r = size.width * 0.17;
        final pen = Paint()
          ..color = no
          ..strokeWidth = 2
          ..strokeCap = StrokeCap.round;
        canvas
          ..drawLine(middle + Offset(-r, -r), middle + Offset(r, r), pen)
          ..drawLine(middle + Offset(r, -r), middle + Offset(-r, r), pen);
      case GridMark.yes:
        canvas.drawCircle(middle, size.width * 0.32, Paint()..color = yes);
    }
  }

  @override
  bool shouldRepaint(_MarkPainter old) =>
      old.mark != mark || old.no != no || old.yes != yes;
}
