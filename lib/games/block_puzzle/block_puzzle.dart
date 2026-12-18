import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'blocks_engine.dart';

final blockPuzzle = GameDefinition(
  id: 'blocks',
  name: 'Block Puzzle',
  category: GameCategory.space,
  skill: 'Spatial planning',
  tagline: 'Three pieces, one court, no rush',
  rules: const [
    'Drag the pieces onto the court, or tap a piece and then a square. Full '
        'rows and columns clear. You get three new pieces once all three are '
        'down.',
    'Every set of three can be placed in some order. Clearing several lines '
        'at once is worth far more than one at a time.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Small pieces. Clear 8 lines to win',
    Difficulty.medium: 'A fair mix. Clear 15 lines to win',
    Difficulty.hard: 'Bigger pieces. Clear 22 lines to win',
    Difficulty.master: 'Mostly big ones. Clear 30 lines to win',
  },
  court: CourtPaints.clay(_art),
  resumable: true,
  build: BlocksScreen.new,
);

CourtArt _art(double s) {
  final m = s * 0.16;
  final t = (s - m * 2) / 5;
  Path shape(List<Spot> spots) => [
    for (final (x, y) in spots)
      Path()..addRect(Rect.fromLTWH(m + t * x, m + t * y, t, t)),
  ].reduce((a, b) => Path.combine(PathOperation.union, a, b));
  return CourtArt(
    lines: [
      shape(const [(0, 0), (0, 1), (0, 2), (1, 2)]),
      shape(const [(1, 0), (2, 0), (1, 1), (2, 1)]),
      shape(const [(2, 2), (2, 3), (3, 3), (3, 4)]),
      shape(const [(0, 3), (1, 3), (0, 4), (1, 4), (2, 4)]),
    ],
    fills: [
      shape(const [(3, 0), (4, 0), (4, 1), (4, 2)]),
    ],
    ball: Offset(m + t * 4.5, m + t * 3.8),
  );
}

class BlocksScreen extends StatefulWidget {
  const BlocksScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<BlocksScreen> createState() => _BlocksScreenState();
}

class _BlocksScreenState extends State<BlocksScreen>
    with SingleTickerProviderStateMixin {
  /// How far above the finger a dragged piece floats, so it stays visible.
  static const _lift = 56.0;

  late final BlocksGame _game = switch (widget.run.restored) {
    final state? => BlocksGame.fromJson(
      widget.run.difficulty,
      widget.run.seed,
      state,
    ),
    null => BlocksGame(widget.run.difficulty, widget.run.seed),
  };
  late final AnimationController _flash = AnimationController(
    vsync: this,
    value: 1,
    duration: const Duration(milliseconds: 380),
  );
  final GlobalKey _boardKey = GlobalKey();
  Set<int> _cleared = const {};
  int? _selected;
  int? _dragging;
  Spot? _over;
  bool _ending = false;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    if (_game.isStuck) _end();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _flash.dispose();
    super.dispose();
  }

  RenderBox? get _boardBox =>
      _boardKey.currentContext?.findRenderObject() as RenderBox?;

  double get _cell => (_boardBox?.size.width ?? 320) / BlocksGame.side;

  Offset _anchor(Piece p) =>
      Offset(p.width * _cell / 2, p.height * _cell + _lift);

  void _follow(int slot, Offset finger) {
    final box = _boardBox;
    final piece = _game.hand[slot];
    if (box == null || piece == null) return;
    final corner = box.globalToLocal(finger - _anchor(piece));
    final spot = ((corner.dx / _cell).round(), (corner.dy / _cell).round());
    final next = _game.fits(slot, spot.$1, spot.$2) ? spot : null;
    if (next != _over) setState(() => _over = next);
  }

  void _drop(int slot) {
    final at = _over;
    setState(() {
      _dragging = null;
      _over = null;
    });
    if (at != null) _place(slot, at.$1, at.$2);
  }

  void _tapBoard(Offset local) {
    final slot = _selected;
    final piece = slot == null ? null : _game.hand[slot];
    if (piece == null) return;
    final (x, y) = (local.dx ~/ _cell, local.dy ~/ _cell);
    // The tapped square may be any part of the piece; prefer its middle.
    final tries = [for (final (dx, dy) in piece.spots) (x - dx, y - dy)]
      ..sort((a, b) {
        double far(Spot s) =>
            (s.$1 + (piece.width - 1) / 2 - x).abs() +
            (s.$2 + (piece.height - 1) / 2 - y).abs();
        return far(a).compareTo(far(b));
      });
    for (final (px, py) in tries) {
      if (_game.fits(slot!, px, py)) {
        _place(slot, px, py);
        return;
      }
    }
    run.feel.wrong();
  }

  void _place(int slot, int x, int y) {
    if (_ending) return;
    final placed = _game.place(slot, x, y);
    if (placed == null) return;
    setState(() {
      _selected = null;
      _cleared = placed.cleared;
    });
    if (placed.cleared.isEmpty) {
      run.feel.tap();
    } else {
      run.feel.right();
      if (!context.calm) _flash.forward(from: 0);
    }
    _game.won || _game.isStuck ? _end() : run.save(_game.toJson());
  }

  void _end() {
    _ending = true;
    _timer = run.clock.schedule(
      Duration(milliseconds: _game.won ? 700 : 1500),
      _finish,
    );
  }

  void _finish() => run.finish(
    GameOutcome(
      won: _game.won,
      score: _game.score,
      performance: _game.performance,
      headline: _game.won ? 'Court cleared' : 'No room left',
      facts: [
        ('Lines', '${_game.lines}'),
        ('Best clear', plural(_game.bestClear, 'line')),
      ],
      metrics: {'lines': _game.lines, 'clear': _game.bestClear},
    ),
  );

  @override
  Widget build(BuildContext context) {
    final court = blockPuzzle.court;
    final slot = _dragging;
    final ghost = slot == null || _over == null || _game.hand[slot] == null
        ? const <int>{}
        : {
            for (final (dx, dy) in _game.hand[slot]!.spots)
              (_over!.$2 + dy) * BlocksGame.side + _over!.$1 + dx,
          };
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Lines', '${min(_game.lines, _game.target)}/${_game.target}'),
        Figure('Score', formatNumber(_game.score)),
      ],
      prompt: _ending && !_game.won
          ? Semantics(
              liveRegion: true,
              child: Text('Nothing fits', style: ArenaType.prompt),
            )
          : null,
      board: AspectRatio(
        aspectRatio: 1,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: court.surround,
            borderRadius: BorderRadius.circular(6),
          ),
          child: GestureDetector(
            key: _boardKey,
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) => _tapBoard(d.localPosition),
            child: Stack(
              fit: StackFit.expand,
              children: [
                AnimatedBuilder(
                  animation: _flash,
                  builder: (_, _) => CustomPaint(
                    painter: _BoardPainter(
                      cells: List.of(_game.cells),
                      ghost: ghost,
                      cleared: _cleared,
                      fade: 1 - _flash.value,
                      court: court,
                      dim: _ending && !_game.won,
                    ),
                  ),
                ),
                // Only a screen reader sees these.
                if (_selected != null) _spokenCells(),
              ],
            ),
          ),
        ),
      ),
      controls: SizedBox(
        height: 124,
        child: Row(
          children: [
            for (var i = 0; i < 3; i++) Expanded(child: _tray(i, court)),
          ],
        ),
      ),
    );
  }

  Widget _spokenCells() => Column(
    children: [
      for (var y = 0; y < BlocksGame.side; y++)
        Expanded(
          child: Row(
            children: [
              for (var x = 0; x < BlocksGame.side; x++)
                Expanded(
                  child: Semantics(
                    button: true,
                    label:
                        'Row ${y + 1}, column ${x + 1}, '
                        '${_game.cells[y * BlocksGame.side + x] ? 'filled' : 'empty'}',
                    onTap: () =>
                        _tapBoard(Offset((x + 0.5) * _cell, (y + 0.5) * _cell)),
                    child: const SizedBox.expand(),
                  ),
                ),
            ],
          ),
        ),
    ],
  );

  Widget _tray(int slot, CourtStyle court) {
    final c = context.arena;
    final piece = _game.hand[slot];
    if (piece == null) return const SizedBox.expand();
    final usable = _game.hasRoomFor(slot);
    final color = court.accent(Theme.of(context).brightness);
    final small = Center(
      child: CustomPaint(
        size: Size(piece.width * 19, piece.height * 19),
        painter: _PiecePainter(piece, color),
      ),
    );
    return Pressable(
      label:
          'Piece ${slot + 1}, ${piece.width} wide, ${piece.height} tall, '
          '${plural(piece.spots.length, 'square')}'
          '${usable ? '' : ', no room for it'}',
      selected: _selected == slot,
      onTap: () {
        run.feel.tap();
        setState(() => _selected = _selected == slot ? null : slot);
      },
      child: Draggable<int>(
        data: slot,
        maxSimultaneousDrags: _ending || _dragging != null && _dragging != slot
            ? 0
            : 1,
        dragAnchorStrategy: (_, _, _) => _anchor(piece),
        onDragStarted: () {
          run.feel.tap();
          setState(() {
            _dragging = slot;
            _selected = null;
          });
        },
        onDragUpdate: (d) => _follow(slot, d.globalPosition),
        onDragEnd: (_) => _drop(slot),
        feedback: Builder(
          builder: (_) => CustomPaint(
            size: Size(piece.width * _cell, piece.height * _cell),
            painter: _PiecePainter(piece, color),
          ),
        ),
        childWhenDragging: const SizedBox.expand(),
        child: AnimatedContainer(
          duration: context.motion(140),
          margin: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: c.surface,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: _selected == slot ? c.ink : c.surface,
              width: 2,
            ),
          ),
          child: Opacity(opacity: usable ? 1 : 0.35, child: small),
        ),
      ),
    );
  }
}

void _paintBlock(Canvas canvas, Rect cell, Color color) => canvas.drawRRect(
  RRect.fromRectAndRadius(
    cell.deflate(cell.width * 0.04),
    Radius.circular(cell.width * 0.1),
  ),
  Paint()..color = color,
);

class _PiecePainter extends CustomPainter {
  _PiecePainter(this.piece, this.color);
  final Piece piece;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final t = size.width / piece.width;
    for (final (x, y) in piece.spots) {
      _paintBlock(canvas, Rect.fromLTWH(x * t, y * t, t, t), color);
    }
  }

  @override
  bool shouldRepaint(_PiecePainter old) =>
      old.piece != piece || old.color != color;
}

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.cells,
    required this.ghost,
    required this.cleared,
    required this.fade,
    required this.court,
    required this.dim,
  });

  final List<bool> cells;
  final Set<int> ghost;
  final Set<int> cleared;
  final double fade;
  final CourtStyle court;
  final bool dim;

  @override
  void paint(Canvas canvas, Size size) {
    const n = BlocksGame.side;
    final t = size.width / n;
    canvas.drawRect(Offset.zero & size, Paint()..color = court.paint);
    final line = Paint()
      ..color = court.line.withValues(alpha: 0.22)
      ..strokeWidth = 1;
    for (var i = 1; i < n; i++) {
      canvas
        ..drawLine(Offset(t * i, 0), Offset(t * i, size.height), line)
        ..drawLine(Offset(0, t * i), Offset(size.width, t * i), line);
    }
    canvas.drawRect(
      (Offset.zero & size).deflate(1),
      Paint()
        ..color = court.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2,
    );
    for (var i = 0; i < n * n; i++) {
      final rect = Rect.fromLTWH(i % n * t, i ~/ n * t, t, t);
      if (cells[i]) {
        _paintBlock(canvas, rect, court.line.withValues(alpha: dim ? 0.6 : 1));
      } else if (ghost.contains(i)) {
        _paintBlock(canvas, rect, court.line.withValues(alpha: 0.45));
      } else if (fade > 0 && cleared.contains(i)) {
        _paintBlock(
          canvas,
          rect.deflate(t * 0.5 * (1 - fade)),
          const Color(0xFFFFC62E).withValues(alpha: fade),
        );
      }
    }
  }

  @override
  bool shouldRepaint(_BoardPainter old) => true;
}
