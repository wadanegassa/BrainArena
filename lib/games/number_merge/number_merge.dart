import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'merge_engine.dart';

final numberMerge = GameDefinition(
  id: 'merge',
  name: 'Number Merge',
  category: GameCategory.strategy,
  skill: 'Planning ahead',
  tagline: 'Slide, join, double',
  rules: const [
    'Swipe to slide every tile. Two of the same join into their sum, and a '
        'new tile appears after each move.',
    'Reach the target tile to win. Keeping the board tidy scores higher, and '
        'you can take back three moves.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Make the 256 tile',
    Difficulty.medium: 'Make the 512 tile',
    Difficulty.hard: 'Make the 1024 tile',
    Difficulty.master: 'Make the 2048 tile',
  },
  court: CourtPaints.grass(_art),
  resumable: true,
  build: MergeScreen.new,
);

CourtArt _art(double s) {
  Path box(double x, double y, double side) => Path()
    ..addRect(
      Rect.fromCenter(
        center: Offset(x * s, y * s),
        width: side * s,
        height: side * s,
      ),
    );
  Path line(double x1, double y1, double x2, double y2) => Path()
    ..moveTo(x1 * s, y1 * s)
    ..lineTo(x2 * s, y2 * s);
  return CourtArt(
    lines: [
      box(0.24, 0.26, 0.16),
      box(0.24, 0.5, 0.16),
      box(0.24, 0.74, 0.16),
      box(0.5, 0.38, 0.22),
      box(0.5, 0.74, 0.16),
      box(0.79, 0.56, 0.3),
      line(0.32, 0.26, 0.39, 0.35),
      line(0.32, 0.5, 0.39, 0.41),
      line(0.32, 0.74, 0.42, 0.74),
      line(0.61, 0.38, 0.69, 0.41),
      line(0.58, 0.74, 0.69, 0.71),
    ],
    ball: Offset(0.79 * s, 0.56 * s),
  );
}

class MergeScreen extends StatefulWidget {
  const MergeScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<MergeScreen> createState() => _MergeScreenState();
}

class _MergeScreenState extends State<MergeScreen> {
  late final MergeGame _game = switch (widget.run.restored) {
    final state? => MergeGame.fromJson(
      widget.run.difficulty,
      widget.run.seed,
      state,
    ),
    null => MergeGame(widget.run.difficulty, widget.run.seed),
  };
  final FocusNode _keys = FocusNode();
  Offset _drag = Offset.zero;
  bool _swiped = false;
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
    _keys.dispose();
    super.dispose();
  }

  void _slide(Slide direction) {
    if (_ending) return;
    final gained = _game.slide(direction);
    if (gained == null) return;
    gained > 0 ? run.feel.bounce() : run.feel.tap();
    setState(() {});
    if (_game.won) {
      _end();
    } else if (_game.isStuck && !_game.canUndo) {
      _end();
    } else {
      run.save(_game.toJson());
    }
  }

  void _end() {
    _ending = true;
    _timer = run.clock.schedule(const Duration(milliseconds: 900), _finish);
  }

  void _finish() => run.finish(
    GameOutcome(
      won: _game.won,
      score: _game.score,
      performance: _game.performance,
      headline: _game.won ? '${_game.target} made' : 'No moves left',
      facts: [
        ('Best tile', '${_game.best}'),
        ('Moves', formatNumber(_game.moves)),
        ('Taken back', '${MergeGame.undos - _game.undosLeft}'),
      ],
      metrics: {'tile': _game.best, 'moves': _game.moves},
    ),
  );

  void _onPan(DragUpdateDetails d) {
    if (_swiped) return;
    _drag += d.delta;
    if (_drag.distance < 22) return;
    _swiped = true;
    _slide(
      _drag.dx.abs() > _drag.dy.abs()
          ? (_drag.dx > 0 ? Slide.right : Slide.left)
          : (_drag.dy > 0 ? Slide.down : Slide.up),
    );
  }

  KeyEventResult _onKey(FocusNode _, KeyEvent event) {
    if (event is KeyUpEvent) return KeyEventResult.ignored;
    final direction = switch (event.logicalKey) {
      LogicalKeyboardKey.arrowLeft => Slide.left,
      LogicalKeyboardKey.arrowRight => Slide.right,
      LogicalKeyboardKey.arrowUp => Slide.up,
      LogicalKeyboardKey.arrowDown => Slide.down,
      _ => null,
    };
    if (direction == null) return KeyEventResult.ignored;
    _slide(direction);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final stuck = _game.isStuck && !_game.won && !_ending;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Target', '${_game.target}'),
        Figure('Score', formatNumber(_game.score)),
      ],
      board: Focus(
        focusNode: _keys,
        autofocus: true,
        onKeyEvent: _onKey,
        child: Semantics(
          label: _spoken,
          excludeSemantics: true,
          onScrollLeft: () => _slide(Slide.left),
          onScrollRight: () => _slide(Slide.right),
          onScrollUp: () => _slide(Slide.up),
          onScrollDown: () => _slide(Slide.down),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onPanStart: (_) {
              _drag = Offset.zero;
              _swiped = false;
            },
            onPanUpdate: _onPan,
            child: Center(
              child: AspectRatio(
                aspectRatio: 1,
                child: _Board(game: _game, spent: _ending && !_game.won),
              ),
            ),
          ),
        ),
      ),
      controls: stuck
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'No moves left. Take the last one back?',
                  textAlign: TextAlign.center,
                  style: ArenaType.body,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: ArenaButton('Finish', quiet: true, onTap: _finish),
                    ),
                    const SizedBox(width: 10),
                    Expanded(child: ArenaButton('Take back', onTap: _undo)),
                  ],
                ),
              ],
            )
          : Row(
              children: [
                GameTool(
                  Icons.undo_rounded,
                  'Take back, ${_game.undosLeft}',
                  onTap: _game.canUndo && !_ending ? _undo : null,
                ),
              ],
            ),
    );
  }

  void _undo() {
    run.feel.tap();
    setState(_game.undo);
    run.save(_game.toJson());
  }

  String get _spoken {
    final c = _game.cells;
    return [
      for (var y = 0; y < MergeGame.side; y++)
        'Row ${y + 1}: ${[for (var x = 0; x < MergeGame.side; x++) c[y * MergeGame.side + x] == 0 ? 'empty' : c[y * MergeGame.side + x]].join(', ')}',
    ].join('. ');
  }
}

class _Board extends StatelessWidget {
  const _Board({required this.game, required this.spent});
  final MergeGame game;
  final bool spent;

  @override
  Widget build(BuildContext context) {
    final court = numberMerge.court;
    return Court(
      style: court.bare,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: LayoutBuilder(
          builder: (context, box) {
            final cell = box.maxWidth / MergeGame.side;
            Widget place(MergeTile t, Widget child, {required bool settled}) =>
                AnimatedPositioned(
                  key: ValueKey(t.id),
                  duration: context.motion(120),
                  curve: Curves.easeOutCubic,
                  left: t.cell % MergeGame.side * cell,
                  top: t.cell ~/ MergeGame.side * cell,
                  width: cell,
                  height: cell,
                  child: child,
                );
            return Stack(
              children: [
                for (var i = 0; i < MergeGame.side * MergeGame.side; i++)
                  Positioned(
                    left: i % MergeGame.side * cell,
                    top: i ~/ MergeGame.side * cell,
                    width: cell,
                    height: cell,
                    child: Container(
                      margin: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: court.surround.withValues(alpha: 0.55),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                for (final t in game.absorbed)
                  place(t, _TileFace(t.value, game.target), settled: false),
                for (final t in game.tiles)
                  place(
                    t,
                    TweenAnimationBuilder(
                      // A new value replays the pop.
                      key: ValueKey(t.value),
                      tween: Tween(
                        begin: game.fresh.contains(t.id) ? 0.0 : 1.14,
                        end: 1.0,
                      ),
                      duration: context.motion(180),
                      curve: Curves.easeOut,
                      builder: (_, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: Opacity(
                        opacity: spent ? 0.6 : 1,
                        child: _TileFace(t.value, game.target),
                      ),
                    ),
                    settled: true,
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _TileFace extends StatelessWidget {
  const _TileFace(this.value, this.target);
  final int value;
  final int target;

  @override
  Widget build(BuildContext context) {
    final t = log(value) / log(target);
    final fill = value >= target
        ? context.arena.ball
        : Color.lerp(const Color(0xFF6F9C42), const Color(0xFFFBFDF6), t)!;
    return Container(
      margin: const EdgeInsets.all(4),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(4),
      ),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          '$value',
          textScaler: TextScaler.noScaling,
          style: ArenaType.score(38).copyWith(
            color: fill.computeLuminance() > 0.26
                ? const Color(0xFF16260A)
                : Colors.white,
          ),
        ),
      ),
    );
  }
}
