import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'sudoku_engine.dart';

final sudoku = GameDefinition(
  id: 'sudoku',
  name: 'Sudoku',
  category: GameCategory.logic,
  skill: 'Logic',
  tagline: 'Nine digits, no guessing',
  rules: const [
    'Fill every row, column and box with 1 to 9, once each.',
    'Stuck? A hint shows you the reasoning, not just the answer. '
        'Each one costs points.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Plenty of digits to start from',
    Difficulty.medium: 'Fewer digits, one clear step at a time',
    Difficulty.hard: 'You will need pencil marks and pairs',
    Difficulty.master: 'Long chains. Set aside an evening',
  },
  court: CourtPaints.hard(_art),
  resumable: true,
  build: SudokuScreen.new,
);

CourtArt _art(double s) {
  final m = s * 0.14;
  final w = s - m * 2;
  final t = w / 3;
  return CourtArt(
    lines: [
      Path()..addRect(Rect.fromLTWH(m, m, w, w)),
      for (final i in [1, 2]) ...[
        Path()
          ..moveTo(m + t * i, m)
          ..lineTo(m + t * i, m + w),
        Path()
          ..moveTo(m, m + t * i)
          ..lineTo(m + w, m + t * i),
        Path()
          ..moveTo(m + t + t / 3 * i, m + t)
          ..lineTo(m + t + t / 3 * i, m + t * 2),
        Path()
          ..moveTo(m + t, m + t + t / 3 * i)
          ..lineTo(m + t * 2, m + t + t / 3 * i),
      ],
    ],
    ball: Offset(m + t * 2.5, m + t * 0.5),
  );
}

SudokuPuzzle _generate((Difficulty, int) request) =>
    SudokuPuzzle.generate(request.$1, request.$2);

class SudokuScreen extends StatefulWidget {
  const SudokuScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<SudokuScreen> createState() => _SudokuScreenState();
}

class _SudokuScreenState extends State<SudokuScreen> {
  SudokuGame? _game;
  int? _selected;
  bool _pencil = false;
  SudokuHint? _hint;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    if (run.restored case final state?) {
      _game = SudokuGame.fromJson(state);
    } else {
      _deal();
    }
  }

  Future<void> _deal() async {
    final puzzle = await compute(_generate, (run.difficulty, run.seed));
    if (mounted) setState(() => _game = SudokuGame(puzzle));
  }

  void _change(VoidCallback action) {
    setState(() {
      action();
      _hint = null;
    });
    final game = _game!;
    if (game.isSolved) {
      _finish(game);
    } else {
      run.save(game.toJson());
    }
  }

  void _finish(SudokuGame game) {
    final time = run.clock.elapsed;
    final par = const [6, 10, 18, 30][run.difficulty.index];
    final over = (time.inSeconds / (par * 60) - 1).clamp(0.0, 2.0);
    final performance = (1 - 0.12 * game.hints - 0.3 * over).clamp(0.1, 1.0);
    final base = const [400, 800, 1500, 2500][run.difficulty.index];
    run.finish(
      GameOutcome(
        won: true,
        score: (base * performance).round(),
        performance: performance,
        headline: game.hints == 0 ? 'Solved, all you' : 'Solved',
        facts: [
          ('Time', formatClock(time)),
          ('Hints', '${game.hints}'),
          ('Par', '$par:00'),
        ],
        metrics: {'hints': game.hints},
      ),
    );
  }

  void _press(int digit) {
    final cell = _selected;
    final game = _game!;
    if (cell == null || game.isGiven(cell)) return;
    if (_pencil && game.values[cell] == 0) {
      run.feel.tap();
      _change(() => game.toggleNote(cell, digit));
      return;
    }
    final before = game.conflicts.length;
    _change(() => game.enter(cell, digit));
    game.conflicts.length > before ? run.feel.wrong() : run.feel.tap();
  }

  void _askHint() {
    final hint = _game!.hint();
    if (hint == null) return;
    run.feel.tap();
    setState(() {
      _game!.hints++;
      _hint = hint;
      _selected = hint.cell;
    });
    run.save(_game!.toJson());
  }

  void _takeHint(SudokuHint hint) {
    run.feel.right();
    _change(
      () => hint.digit == 0
          ? _game!.erase(hint.cell)
          : _game!.enter(hint.cell, hint.digit),
    );
  }

  @override
  Widget build(BuildContext context) {
    final game = _game;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Hints', '${game?.hints ?? 0}'),
        ClockFigure('Time', run.clock),
      ],
      board: AspectRatio(
        aspectRatio: 1,
        child: game == null
            ? Center(
                child: Text(
                  'Setting the board',
                  style: ArenaType.body.copyWith(color: context.arena.muted),
                ),
              )
            : SudokuBoard(
                game: game,
                selected: _selected,
                focus: _hint?.focus ?? const {},
                onSelect: (cell) {
                  run.feel.tap();
                  setState(() {
                    _selected = cell;
                    _hint = null;
                  });
                },
              ),
      ),
      controls: SizedBox(
        height: 196,
        child: AnimatedSwitcher(
          duration: context.motion(180),
          child: switch (_hint) {
            final hint? => _HintCard(
              hint: hint,
              onTake: () => _takeHint(hint),
              onDismiss: () => setState(() => _hint = null),
            ),
            null => _Controls(
              game: game,
              enabled: game != null,
              pencil: _pencil,
              onPencil: () {
                run.feel.tap();
                setState(() => _pencil = !_pencil);
              },
              onUndo: () => _change(game!.undo),
              onErase: () {
                if (_selected case final cell?) {
                  _change(() => game!.erase(cell));
                }
              },
              onHint: _askHint,
              onDigit: _press,
            ),
          },
        ),
      ),
    );
  }
}

class SudokuBoard extends StatelessWidget {
  const SudokuBoard({
    super.key,
    required this.game,
    required this.selected,
    required this.focus,
    required this.onSelect,
  });

  final SudokuGame game;
  final int? selected;
  final Set<int> focus;
  final ValueChanged<int> onSelect;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final dark = Theme.of(context).brightness;
    final paint = sudoku.court.paint;
    final accent = sudoku.court.accent(dark);
    final conflicts = game.conflicts;
    final chosen = selected == null ? 0 : game.values[selected!];
    final near = selected == null ? const <int>{} : peers[selected!];

    return Container(
      decoration: BoxDecoration(
        color: c.surface,
        border: Border.all(color: accent, width: 2.5),
        borderRadius: BorderRadius.circular(4),
      ),
      child: CustomPaint(
        foregroundPainter: _GridLines(c.line, accent),
        child: Column(
          children: [
            for (var r = 0; r < 9; r++)
              Expanded(
                child: Row(
                  children: [
                    for (var i = r * 9; i < r * 9 + 9; i++)
                      Expanded(
                        child: _SudokuCell(
                          cell: i,
                          value: game.values[i],
                          notes: game.notes[i],
                          given: game.isGiven(i),
                          conflict: conflicts.contains(i),
                          selected: i == selected,
                          accent: accent,
                          fill: i == selected
                              ? paint
                              : focus.contains(i)
                              ? c.ball.withValues(alpha: 0.32)
                              : chosen != 0 && game.values[i] == chosen
                              ? accent.withValues(alpha: 0.3)
                              : near.contains(i)
                              ? accent.withValues(alpha: 0.09)
                              : null,
                          onTap: () => onSelect(i),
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

class _SudokuCell extends StatelessWidget {
  const _SudokuCell({
    required this.cell,
    required this.value,
    required this.notes,
    required this.given,
    required this.conflict,
    required this.selected,
    required this.accent,
    required this.fill,
    required this.onTap,
  });

  final int cell;
  final int value;
  final int notes;
  final bool given;
  final bool conflict;
  final bool selected;
  final Color accent;
  final Color? fill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final color = selected
        ? Colors.white
        : conflict
        ? c.danger
        : given
        ? c.ink
        : accent;
    return Semantics(
      button: true,
      selected: selected,
      excludeSemantics: true,
      onTap: onTap,
      label:
          'Row ${rowOf(cell) + 1}, column ${colOf(cell) + 1}, '
          '${value == 0 ? 'empty' : value}${given ? ', given' : ''}'
          '${conflict ? ', repeats' : ''}',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => onTap(),
        child: ColoredBox(
          color: fill ?? Colors.transparent,
          child: LayoutBuilder(
            builder: (context, box) {
              final side = box.maxWidth;
              if (value != 0) {
                return Center(
                  child: Text(
                    '$value',
                    textScaler: TextScaler.noScaling,
                    style:
                        ArenaType.digit(
                          side * 0.6,
                          weight: given ? 720 : 520,
                        ).copyWith(
                          color: color,
                          // Colour alone must not carry the mistake.
                          decoration: conflict
                              ? TextDecoration.underline
                              : null,
                          decorationColor: color,
                        ),
                  ),
                );
              }
              if (notes == 0) return const SizedBox.expand();
              return Stack(
                children: [
                  for (var d = 1; d <= 9; d++)
                    if (notes & (1 << d) != 0)
                      Align(
                        alignment: Alignment(
                          (d - 1) % 3 * 0.8 - 0.8,
                          (d - 1) ~/ 3 * 0.8 - 0.8,
                        ),
                        child: Text(
                          '$d',
                          textScaler: TextScaler.noScaling,
                          style: ArenaType.digit(
                            side * 0.28,
                            weight: 560,
                          ).copyWith(color: selected ? Colors.white : c.muted),
                        ),
                      ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _GridLines extends CustomPainter {
  _GridLines(this.thin, this.thick);
  final Color thin;
  final Color thick;

  @override
  void paint(Canvas canvas, Size size) {
    final cell = size.width / 9;
    for (final bold in [false, true]) {
      final paint = Paint()
        ..color = bold ? thick : thin
        ..strokeWidth = bold ? 2 : 1;
      for (var i = 1; i < 9; i++) {
        if ((i % 3 == 0) != bold) continue;
        final at = cell * i;
        canvas
          ..drawLine(Offset(at, 0), Offset(at, size.height), paint)
          ..drawLine(Offset(0, at), Offset(size.width, at), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_GridLines old) => old.thin != thin || old.thick != thick;
}

class _Controls extends StatelessWidget {
  const _Controls({
    required this.game,
    required this.enabled,
    required this.pencil,
    required this.onPencil,
    required this.onUndo,
    required this.onErase,
    required this.onHint,
    required this.onDigit,
  });

  final SudokuGame? game;
  final bool enabled;
  final bool pencil;
  final VoidCallback onPencil;
  final VoidCallback onUndo;
  final VoidCallback onErase;
  final VoidCallback onHint;
  final ValueChanged<int> onDigit;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: [
        Row(
          children: [
            GameTool(
              Icons.undo_rounded,
              'Undo',
              onTap: enabled && game!.canUndo ? onUndo : null,
            ),
            GameTool(
              Icons.backspace_outlined,
              'Erase',
              onTap: enabled ? onErase : null,
            ),
            GameTool(
              Icons.edit_outlined,
              'Notes',
              onTap: enabled ? onPencil : null,
              on: pencil,
            ),
            GameTool(
              Icons.lightbulb_outline_rounded,
              'Hint',
              onTap: enabled ? onHint : null,
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            for (var d = 1; d <= 9; d++)
              Expanded(
                child: Builder(
                  builder: (context) {
                    final left = game?.remaining(d) ?? 9;
                    return Pressable(
                      label: '$d, $left left',
                      onTap: enabled && left > 0 || pencil && enabled
                          ? () => onDigit(d)
                          : null,
                      child: Container(
                        height: 72,
                        margin: const EdgeInsets.symmetric(horizontal: 2),
                        decoration: BoxDecoration(
                          color: left > 0 ? c.surface : null,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Opacity(
                          opacity: left > 0 ? 1 : 0.3,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text('$d', style: ArenaType.digit(27)),
                              const SizedBox(height: 5),
                              Text(
                                '$left',
                                style: ArenaType.small.copyWith(
                                  color: c.muted,
                                  height: 1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _HintCard extends StatelessWidget {
  const _HintCard({
    required this.hint,
    required this.onTake,
    required this.onDismiss,
  });

  final SudokuHint hint;
  final VoidCallback onTake;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Expanded(
        child: Center(
          child: SingleChildScrollView(
            child: Semantics(
              liveRegion: true,
              child: Text(
                hint.text,
                textAlign: TextAlign.center,
                style: ArenaType.body,
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: ArenaButton("I'll do it", quiet: true, onTap: onDismiss),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: ArenaButton(
              hint.digit == 0 ? 'Clear it' : 'Place ${hint.digit}',
              onTap: onTake,
            ),
          ),
        ],
      ),
    ],
  );
}
