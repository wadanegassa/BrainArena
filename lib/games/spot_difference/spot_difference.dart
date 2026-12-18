import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'difference_engine.dart';

final spotDifference = GameDefinition(
  id: 'difference',
  name: 'Spot the Difference',
  category: GameCategory.focus,
  skill: 'Visual attention',
  tagline: 'Two courts, not quite the same',
  rules: const [
    'The two courts differ in a few places. Tap each difference on either '
        'one.',
    'Five pairs of courts. A wrong tap costs a life, and so does running out '
        'of time. You have three.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Three plain differences each time',
    Difficulty.medium: 'More on the court, and things may turn',
    Difficulty.hard: 'Four differences in shape, turn and size',
    Difficulty.master: 'Five, and some are very slight',
  },
  court: CourtPaints.squash(_art),
  build: DifferenceScreen.new,
);

CourtArt _art(double s) {
  Path circle(double x, double y, double r) =>
      Path()
        ..addOval(Rect.fromCircle(center: Offset(x * s, y * s), radius: r * s));
  Path cone(double x, double y) => Path()
    ..moveTo(x * s, (y - 0.08) * s)
    ..lineTo((x + 0.08) * s, (y + 0.07) * s)
    ..lineTo((x - 0.08) * s, (y + 0.07) * s)
    ..close();
  Path box(double x, double y) => Path()
    ..addRect(
      Rect.fromCenter(
        center: Offset(x * s, y * s),
        width: s * 0.13,
        height: s * 0.13,
      ),
    );
  Path frame(double y) =>
      Path()..addRect(Rect.fromLTWH(s * 0.14, y * s, s * 0.72, s * 0.32));
  return CourtArt(
    lines: [
      frame(0.14),
      frame(0.54),
      circle(0.28, 0.3, 0.07),
      circle(0.28, 0.7, 0.07),
      box(0.72, 0.3),
    ],
    fills: [cone(0.5, 0.3), cone(0.5, 0.7)],
    ball: Offset(0.72 * s, 0.7 * s),
  );
}

class DifferenceScreen extends StatefulWidget {
  const DifferenceScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<DifferenceScreen> createState() => _DifferenceScreenState();
}

class _DifferenceScreenState extends State<DifferenceScreen> {
  late final DifferenceGame _game = DifferenceGame(
    widget.run.difficulty,
    widget.run.seed,
  );
  Duration _began = Duration.zero;

  /// Between rounds: everything is shown and taps are ignored.
  bool _resting = false;
  bool _late = false;
  int? _wrong;
  ClockTimer? _bell;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    _open();
  }

  @override
  void dispose() {
    _bell?.cancel();
    _timer?.cancel();
    super.dispose();
  }

  void _open() {
    _began = run.clock.elapsed;
    _resting = false;
    _late = false;
    _wrong = null;
    _bell = run.clock.schedule(_game.limit, _timeUp);
  }

  void _timeUp() {
    run.feel.wrong();
    _game.timeUp();
    setState(() => _late = true);
    _rest(2400);
  }

  void _rest(int ms) {
    _bell?.cancel();
    _timer?.cancel();
    setState(() => _resting = true);
    _timer = run.clock.schedule(Duration(milliseconds: ms), _next);
  }

  void _tap(int patch) {
    if (_resting) return;
    final used = run.clock.elapsed - _began;
    final left = 1 - used.inMilliseconds / _game.limit.inMilliseconds;
    switch (_game.tap(patch, left)) {
      case Spotting.ignored:
        return;
      case Spotting.hit:
        run.feel.right();
        setState(() => _wrong = null);
      case Spotting.complete:
        run.feel.right();
        setState(() => _wrong = null);
        _rest(1100);
      case Spotting.miss:
        run.feel.wrong();
        setState(() => _wrong = patch);
        if (_game.misses >= DifferenceGame.lives) {
          _rest(2400);
        } else {
          _timer?.cancel();
          _timer = run.clock.schedule(
            const Duration(milliseconds: 600),
            () => setState(() => _wrong = null),
          );
        }
    }
  }

  void _next() {
    if (_game.misses < DifferenceGame.lives) _game.advance();
    if (!_game.isOver) {
      setState(_open);
      return;
    }
    run.finish(
      GameOutcome(
        won: _game.won,
        score: _game.score,
        performance: _game.performance,
        headline: !_game.won
            ? 'Out of lives'
            : _game.spotted == _game.total && _game.misses == 0
            ? 'Nothing gets past you'
            : 'Sharp eyes',
        facts: [
          ('Spotted', '${_game.spotted} of ${_game.total}'),
          ('Lives lost', '${_game.misses}'),
        ],
        metrics: {'spotted': _game.spotted},
      ),
    );
  }

  String get _prompt {
    final left = _game.scene.changed.length - _game.found.length;
    if (_late) return "Time's up";
    if (left == 0) return 'All found';
    return _game.misses >= DifferenceGame.lives
        ? 'Here they are'
        : '$left to find';
  }

  @override
  Widget build(BuildContext context) {
    final court = spotDifference.court;
    final scene = _game.scene;
    final shown = _resting ? scene.changed : _game.found;
    Widget half(List<SceneItem?> items, String name) => AspectRatio(
      aspectRatio: scene.columns / scene.rows,
      child: _Scene(
        name: name,
        scene: scene,
        items: items,
        found: shown,
        wrong: _wrong,
        onTap: _tap,
      ),
    );
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Court', '${min(_game.number, 5)}/${DifferenceGame.rounds}'),
        Figure('Score', '${_game.score}'),
        Lives(left: DifferenceGame.lives - _game.misses),
      ],
      prompt: Column(
        children: [
          Semantics(
            liveRegion: true,
            child: Text(_prompt, style: ArenaType.prompt),
          ),
          const SizedBox(height: 14),
          TimeLine(
            key: ValueKey(_game.number),
            clock: run.clock,
            from: _began,
            length: _game.limit,
            color: court.accent(Theme.of(context).brightness),
            active: !_resting,
          ),
        ],
      ),
      board: LayoutBuilder(
        builder: (context, box) {
          final upright = box.maxHeight > box.maxWidth * 0.9;
          return Flex(
            direction: upright ? Axis.vertical : Axis.horizontal,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(child: half(scene.left, 'First court')),
              const SizedBox.square(dimension: 10),
              Flexible(child: half(scene.right, 'Second court')),
            ],
          );
        },
      ),
    );
  }
}

class _Scene extends StatelessWidget {
  const _Scene({
    required this.name,
    required this.scene,
    required this.items,
    required this.found,
    required this.wrong,
    required this.onTap,
  });

  final String name;
  final ScenePair scene;
  final List<SceneItem?> items;
  final Set<int> found;
  final int? wrong;
  final ValueChanged<int> onTap;

  static String _describe(SceneItem? item) {
    if (item == null) return 'empty';
    final tone = switch (item.tone) {
      Tone.line => 'white',
      Tone.ball => 'yellow',
      Tone.shade => 'dark',
    };
    final turn = item.eighths % 8 == 0
        ? ''
        : ', turned ${item.eighths % 8 * 45}';
    return '${item.scale < 0.55 ? 'small ' : ''}$tone ${item.mark.name}$turn';
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _ScenePainter(scene, items, found, wrong, spotDifference.court),
    child: Padding(
      padding: const EdgeInsets.all(_ScenePainter.border),
      child: Column(
        children: [
          for (var y = 0; y < scene.rows; y++)
            Expanded(
              child: Row(
                children: [
                  for (var x = 0; x < scene.columns; x++)
                    Expanded(child: _patch(y * scene.columns + x)),
                ],
              ),
            ),
        ],
      ),
    ),
  );

  Widget _patch(int i) => Semantics(
    button: true,
    label:
        '$name, row ${i ~/ scene.columns + 1}, column ${i % scene.columns + 1}, '
        '${_describe(items[i])}${found.contains(i) ? ', found' : ''}',
    onTap: () => onTap(i),
    child: GestureDetector(
      key: ValueKey('$name-$i'),
      behavior: HitTestBehavior.opaque,
      onTapUp: (_) => onTap(i),
      child: const SizedBox.expand(),
    ),
  );
}

class _ScenePainter extends CustomPainter {
  _ScenePainter(this.scene, this.items, Set<int> found, this.wrong, this.court)
    : found = Set.of(found);

  static const border = 8.0;

  final ScenePair scene;
  final List<SceneItem?> items;
  final Set<int> found;
  final int? wrong;
  final CourtStyle court;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(6),
    );
    final inner = (Offset.zero & size).deflate(border);
    canvas
      ..drawRRect(outer, Paint()..color = court.surround)
      ..drawRect(inner, Paint()..color = court.paint)
      ..drawRect(
        inner,
        Paint()
          ..color = court.line.withValues(alpha: 0.9)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2,
      );
    final w = inner.width / scene.columns;
    final h = inner.height / scene.rows;
    final side = min(w, h);
    for (final (i, item) in items.indexed) {
      final middle =
          inner.topLeft +
          Offset((i % scene.columns + 0.5) * w, (i ~/ scene.columns + 0.5) * h);
      if (item != null) {
        canvas
          ..save()
          ..translate(middle.dx + item.dx * side, middle.dy + item.dy * side)
          ..rotate(item.eighths * pi / 4)
          ..scale(side * item.scale / 2);
        _mark(canvas, item, switch (item.tone) {
          Tone.line => court.line,
          Tone.ball => const Color(0xFFFFC62E),
          Tone.shade => const Color(0xFF4F0A22),
        });
        canvas.restore();
      }
      if (found.contains(i)) {
        canvas
          ..drawCircle(
            middle,
            side * 0.47,
            Paint()
              ..color = const Color(0xFF13201F)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 6,
          )
          ..drawCircle(
            middle,
            side * 0.47,
            Paint()
              ..color = const Color(0xFFFFC62E)
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3,
          );
      }
      if (i == wrong) {
        final r = side * 0.3;
        final pen = Paint()
          ..color = court.line
          ..strokeWidth = 5
          ..strokeCap = StrokeCap.round;
        canvas
          ..drawRect(
            Rect.fromCenter(center: middle, width: w, height: h),
            Paint()..color = const Color(0xB0000000),
          )
          ..drawLine(middle + Offset(-r, -r), middle + Offset(r, r), pen)
          ..drawLine(middle + Offset(r, -r), middle + Offset(-r, r), pen);
      }
    }
  }

  /// Draws within a circle of radius 1.
  static void _mark(Canvas canvas, SceneItem item, Color color) {
    final fill = Paint()..color = color;
    final pen = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.3;
    switch (item.mark) {
      case Mark.ball:
        canvas.drawCircle(Offset.zero, 0.78, fill);
      case Mark.ring:
        canvas.drawCircle(Offset.zero, 0.66, pen);
      case Mark.cone:
        canvas.drawPath(
          Path()..addPolygon(const [
            Offset(0, -0.9),
            Offset(0.8, 0.65),
            Offset(-0.8, 0.65),
          ], true),
          fill,
        );
      case Mark.block:
        canvas.drawRect(const Rect.fromLTRB(-0.66, -0.66, 0.66, 0.66), fill);
      case Mark.bar:
        canvas.drawRect(const Rect.fromLTRB(-0.95, -0.22, 0.95, 0.22), fill);
      case Mark.cross:
        canvas
          ..drawRect(const Rect.fromLTRB(-0.85, -0.22, 0.85, 0.22), fill)
          ..drawRect(const Rect.fromLTRB(-0.22, -0.85, 0.22, 0.85), fill);
      case Mark.dome:
        canvas.drawArc(
          const Rect.fromLTRB(-0.85, -0.45, 0.85, 1.25),
          pi,
          pi,
          true,
          fill,
        );
      case Mark.corner:
        canvas.drawPath(
          Path()
            ..moveTo(-0.55, -0.8)
            ..lineTo(-0.55, 0.6)
            ..lineTo(0.75, 0.6),
          pen,
        );
    }
  }

  @override
  bool shouldRepaint(_ScenePainter old) =>
      old.items != items ||
      old.wrong != wrong ||
      old.found.length != found.length;
}
