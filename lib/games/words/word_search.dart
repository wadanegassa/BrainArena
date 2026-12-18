import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'search_engine.dart';

final wordSearch = GameDefinition(
  id: 'search',
  name: 'Word Search',
  category: GameCategory.words,
  skill: 'Vocabulary',
  tagline: 'A theme, and the words hiding in it',
  rules: const [
    'Drag along a word to mark it, or tap its first and last letters. Words '
        'run in straight lines.',
    'All the words share a theme. A hint shows you where one starts, and '
        'costs a few points.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Six words, across and down',
    Difficulty.medium: 'Eight words, diagonals too',
    Difficulty.hard: 'Ten words, some of them backwards',
    Difficulty.master: 'Eleven words, with only their first letters listed',
  },
  court: CourtPaints.carpet(_art),
  resumable: true,
  build: WordSearchScreen.new,
);

CourtArt _art(double s) {
  final step = s * 0.17;
  Offset at(int x, int y) => Offset(s * 0.16 + step * x, s * 0.16 + step * y);
  Path capsule(Offset a, Offset b) {
    final length = (b - a).distance;
    return Path()..addRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTRB(-s * 0.07, -s * 0.07, length + s * 0.07, s * 0.07),
        Radius.circular(s * 0.07),
      ),
    );
  }

  Path placed(Offset a, Offset b) => capsule(a, b).transform(
    (Matrix4.translationValues(
      a.dx,
      a.dy,
      0,
    )..rotateZ((b - a).direction)).storage,
  );
  const marked = {
    (0, 0),
    (1, 1),
    (2, 2),
    (3, 3),
    (1, 4),
    (2, 4),
    (3, 4),
    (4, 4),
  };
  return CourtArt(
    lines: [placed(at(0, 0), at(3, 3)), placed(at(1, 4), at(4, 4))],
    fills: [
      for (var y = 0; y < 5; y++)
        for (var x = 0; x < 5; x++)
          if ((x, y) != (0, 0))
            Path()..addOval(
              Rect.fromCircle(
                center: at(x, y),
                radius: s * (marked.contains((x, y)) ? 0.026 : 0.014),
              ),
            ),
    ],
    ball: at(0, 0),
  );
}

class WordSearchScreen extends StatefulWidget {
  const WordSearchScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<WordSearchScreen> createState() => _WordSearchScreenState();
}

class _WordSearchScreenState extends State<WordSearchScreen> {
  late final WordSearch _search = WordSearch.generate(
    widget.run.difficulty,
    widget.run.seed,
  );
  final Set<int> _found = {};
  int _hints = 0;

  /// Words already hinted, so the same one is not paid for twice.
  int? _hinted;
  int? _from;
  Run _trail = const [];
  bool _moved = false;
  bool _ending = false;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    if (run.restored case final state?) {
      _found.addAll((state['found'] as List).cast<int>());
      _hints = state['hints'] as int;
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _save() => run.save({'found': _found.toList(), 'hints': _hints});

  int? _cellAt(Offset p, double side) {
    final n = _search.side;
    final (x, y) = (p.dx ~/ (side / n), p.dy ~/ (side / n));
    if (p.dx < 0 || p.dy < 0 || x >= n || y >= n) return null;
    return y * n + x;
  }

  void _start(Offset p, double side) {
    final cell = _cellAt(p, side);
    if (cell == null || _ending) return;
    _moved = false;
    if (_from == null) {
      run.feel.tap();
      setState(() {
        _from = cell;
        _trail = [cell];
      });
    } else {
      // Second tap of a tapped word.
      setState(() => _trail = _search.between(_from!, cell));
    }
  }

  void _move(Offset p, double side) {
    final n = _search.side;
    if (_from == null || _ending) return;
    final cell =
        (p.dy ~/ (side / n)).clamp(0, n - 1) * n +
        (p.dx ~/ (side / n)).clamp(0, n - 1);
    final next = _search.between(_from!, cell);
    if (next.length > 1) _moved = true;
    if (next.length == _trail.length && next.last == _trail.last) return;
    setState(() => _trail = next);
  }

  void _end() {
    if (_from == null) return;
    // A single tap waits for the second one.
    if (_trail.length == 1 && !_moved) return;
    _judge();
  }

  void _judge() {
    final word = _trail.length < 2 ? -1 : _search.match(_trail);
    setState(() {
      _from = null;
      _trail = const [];
    });
    if (word < 0 || !_found.add(word)) return;
    run.feel.right();
    if (_hinted == word) _hinted = null;
    if (_found.length < _search.words.length) {
      _save();
      return;
    }
    _ending = true;
    final time = run.clock.elapsed;
    _timer = run.clock.schedule(
      const Duration(milliseconds: 700),
      () => _finish(time),
    );
  }

  void _tapSpoken(int cell) {
    if (_ending) return;
    if (_from == null) {
      setState(() {
        _from = cell;
        _trail = [cell];
      });
    } else {
      _trail = _search.between(_from!, cell);
      _judge();
    }
  }

  void _hint() {
    final left = [
      for (var i = 0; i < _search.words.length; i++)
        if (!_found.contains(i)) i,
    ];
    if (left.isEmpty || _hinted != null) return;
    run.feel.tap();
    setState(() {
      _hints++;
      _hinted = left.first;
    });
    _save();
  }

  void _finish(Duration time) {
    final par = const [90, 180, 300, 480][run.difficulty.index];
    final over = (time.inSeconds / par - 1).clamp(0.0, 2.0);
    final performance = (1 - 0.07 * _hints - 0.22 * over).clamp(0.15, 1.0);
    final base = const [300, 700, 1200, 2000][run.difficulty.index];
    run.finish(
      GameOutcome(
        won: true,
        score: (base * performance).round(),
        performance: performance,
        headline: 'Every word found',
        facts: [
          ('Time', formatClock(time)),
          ('Words', '${_search.words.length}'),
          ('Hints', '$_hints'),
        ],
        metrics: {'words': _search.words.length, 'hints': _hints},
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final court = wordSearch.court;
    final n = _search.side;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Found', '${_found.length}/${_search.words.length}'),
        Figure('Hints', '$_hints'),
        ClockFigure('Time', run.clock),
      ],
      prompt: FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(_search.theme, style: ArenaType.prompt),
      ),
      board: AspectRatio(
        aspectRatio: 1,
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: court.surround,
            borderRadius: BorderRadius.circular(6),
          ),
          child: LayoutBuilder(
            builder: (context, box) {
              final side = box.maxWidth;
              return Listener(
                // Raw pointers, so a drag starts on the very first letter.
                key: const ValueKey('letters'),
                behavior: HitTestBehavior.opaque,
                onPointerDown: (e) => _start(e.localPosition, side),
                onPointerMove: (e) => _move(e.localPosition, side),
                onPointerUp: (_) => _end(),
                onPointerCancel: (_) => setState(() {
                  _from = null;
                  _trail = const [];
                }),
                child: CustomPaint(
                  painter: _LettersPainter(
                    search: _search,
                    found: _found,
                    trail: _trail,
                    hint: _hinted == null
                        ? null
                        : _search.places[_hinted!].first,
                    court: court,
                  ),
                  child: Column(
                    children: [
                      for (var y = 0; y < n; y++)
                        Expanded(
                          child: Row(
                            children: [
                              for (var x = 0; x < n; x++)
                                Expanded(
                                  child: Semantics(
                                    button: true,
                                    label:
                                        '${_search.letters[y * n + x]}, row ${y + 1}, column ${x + 1}',
                                    selected: _trail.contains(y * n + x),
                                    onTap: () => _tapSpoken(y * n + x),
                                    child: const SizedBox.expand(),
                                  ),
                                ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ),
      controls: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: Wrap(
              spacing: 14,
              runSpacing: 7,
              children: [
                for (final (i, word) in _search.words.indexed)
                  Text(
                    _found.contains(i) || run.difficulty != Difficulty.master
                        ? word
                        : '${word[0]}${' ·' * (word.length - 1)}',
                    style: ArenaType.bodyStrong.copyWith(
                      color: _found.contains(i) ? c.muted : c.ink,
                      decoration: _found.contains(i)
                          ? TextDecoration.lineThrough
                          : null,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          RoundIconButton(
            Icons.lightbulb_outline_rounded,
            label: 'Hint',
            background: c.raised,
            onTap: _ending || _hinted != null ? null : _hint,
          ),
        ],
      ),
    );
  }
}

class _LettersPainter extends CustomPainter {
  _LettersPainter({
    required this.search,
    required Set<int> found,
    required this.trail,
    required this.hint,
    required this.court,
  }) : found = Set.of(found);

  final WordSearch search;
  final Set<int> found;
  final Run trail;
  final int? hint;
  final CourtStyle court;

  @override
  void paint(Canvas canvas, Size size) {
    final n = search.side;
    final t = size.width / n;
    Offset middle(int cell) =>
        Offset((cell % n + 0.5) * t, (cell ~/ n + 0.5) * t);
    canvas.drawRect(Offset.zero & size, Paint()..color = court.paint);
    for (final i in found) {
      final run = search.places[i];
      canvas.drawLine(
        middle(run.first),
        middle(run.last),
        Paint()
          ..color = court.surround
          ..strokeWidth = t * 0.76
          ..strokeCap = StrokeCap.round,
      );
    }
    if (hint case final cell?) {
      canvas.drawCircle(
        middle(cell),
        t * 0.43,
        Paint()
          ..color = const Color(0xFFFFC62E)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3,
      );
    }
    if (trail.isNotEmpty) {
      final (a, b) = (middle(trail.first), middle(trail.last));
      final paint = Paint()
        ..color = court.line
        ..strokeWidth = t * 0.8
        ..strokeCap = StrokeCap.round;
      a == b
          ? canvas.drawCircle(a, t * 0.4, paint)
          : canvas.drawLine(a, b, paint);
    }
    final lit = trail.toSet();
    for (var cell = 0; cell < n * n; cell++) {
      final text = TextPainter(
        text: TextSpan(
          text: search.letters[cell],
          style: ArenaType.digit(
            t * 0.56,
            weight: 640,
          ).copyWith(color: lit.contains(cell) ? court.surround : court.line),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      text
        ..paint(canvas, middle(cell) - Offset(text.width / 2, text.height / 2))
        ..dispose();
    }
    canvas.drawRect(
      (Offset.zero & size).deflate(1),
      Paint()
        ..color = court.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = min(2, t),
    );
  }

  @override
  bool shouldRepaint(_LettersPainter old) =>
      old.trail != trail ||
      old.found.length != found.length ||
      old.hint != hint;
}
