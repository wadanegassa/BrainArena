import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'board_view.dart';
import 'ricochet_engine.dart';

final ricochet = GameDefinition(
  id: 'ricochet',
  name: 'Ricochet',
  category: GameCategory.space,
  skill: 'Spatial reasoning',
  tagline: 'Call where the ball comes out',
  rules: const [
    'A ball enters the court and turns at every mirror. '
        'Follow it in your head, then tap the gate where it leaves.',
    'Ten shots. Three misses and the game is over. '
        'More bounces and quicker calls score higher.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'A small court, up to three bounces',
    Difficulty.medium: 'Three to six bounces',
    Difficulty.hard: 'A crowded court, five bounces or more',
    Difficulty.master: 'The mirrors vanish before you can answer',
  },
  court: CourtPaints.clay(_art),
  build: RicochetScreen.new,
);

CourtArt _art(double s) {
  Offset p(double x, double y) => Offset(x * s, y * s);
  Path line(Offset a, Offset b) => Path()
    ..moveTo(a.dx, a.dy)
    ..lineTo(b.dx, b.dy);
  Path bar(double x, double y, {required bool rising}) {
    final d = rising ? 0.085 : -0.085;
    return line(p(x - 0.085, y + d), p(x + 0.085, y - d));
  }

  return CourtArt(
    lines: [
      line(p(0.5, 0), p(0.5, 1)),
      Path()..addOval(Rect.fromCircle(center: p(0.5, 0.5), radius: s * 0.16)),
      bar(0.64, 0.82, rising: false),
      bar(0.25, 0.25, rising: true),
      bar(0.78, 0.25, rising: false),
      Path()
        ..moveTo(s * 0.25, s)
        ..lineTo(s * 0.25, s * 0.25)
        ..lineTo(s * 0.78, s * 0.25)
        ..lineTo(s * 0.78, s * 0.7),
    ],
    ball: p(0.78, 0.7),
  );
}

enum _Phase { study, aim, flight, verdict }

class RicochetScreen extends StatefulWidget {
  const RicochetScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<RicochetScreen> createState() => _RicochetScreenState();
}

class _RicochetScreenState extends State<RicochetScreen>
    with SingleTickerProviderStateMixin {
  static const _lives = 3;

  late final Random _random = Random(widget.run.seed);
  late final AnimationController _flight = AnimationController(vsync: this)
    ..addListener(_onFlight)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _land();
    });

  int _number = 0;
  int _score = 0;
  int _correct = 0;
  int _misses = 0;
  int _bounces = 0;
  int _bouncesHeard = 0;
  late RicochetRound _round;
  late RicochetBoard _board;
  _Phase _phase = _Phase.aim;
  Gate? _picked;
  int _gained = 0;
  Duration _phaseStart = Duration.zero;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    _serve();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _flight.dispose();
    super.dispose();
  }

  void _serve() {
    _round = RicochetRound.at(run.difficulty, _number);
    _board = RicochetBoard.random(
      _random,
      size: _round.size,
      mirrors: _round.mirrors,
      minBounces: _round.minBounces,
      maxBounces: _round.maxBounces,
    );
    _number++;
    _picked = null;
    _bouncesHeard = 0;
    _flight.value = 0;
    if (_round.study case final study?) {
      _enter(_Phase.study);
      _timer = run.clock.schedule(study, () => setState(_aim));
    } else {
      _aim();
    }
  }

  void _enter(_Phase phase) {
    _phase = phase;
    _phaseStart = run.clock.elapsed;
  }

  void _aim() {
    _enter(_Phase.aim);
    _timer = run.clock.schedule(_round.limit, () => _call(null));
  }

  double get _timeLeft =>
      1 -
      (run.clock.elapsed - _phaseStart).inMilliseconds /
          _round.limit.inMilliseconds;

  /// [gate] is null when time ran out.
  void _call(Gate? gate) {
    if (_phase != _Phase.aim) return;
    _timer?.cancel();
    final shot = _board.shot;
    final right = gate == shot.exit;
    _gained = right
        ? ricochetPoints(bounces: shot.bounces.length, timeLeft: _timeLeft)
        : 0;
    run.feel.tap();
    setState(() {
      _picked = gate;
      _phase = _Phase.flight;
    });
    _flight.duration = context.calm
        ? const Duration(milliseconds: 1)
        : Duration(milliseconds: 90 * (shot.path.length + 1));
    _flight.forward(from: 0);
  }

  void _onFlight() {
    if (_phase == _Phase.flight) {
      final shot = _board.shot;
      final step = (_flight.value * (shot.path.length + 1)).floor() - 1;
      final passed = shot.bounces.where((b) => b <= step).length;
      if (passed > _bouncesHeard && _flight.value < 1) run.feel.bounce();
      _bouncesHeard = passed;
    }
    setState(() {});
  }

  void _land() {
    if (_phase != _Phase.flight) return;
    final right = _picked == _board.shot.exit;
    setState(() {
      _phase = _Phase.verdict;
      if (right) {
        _correct++;
        _score += _gained;
        _bounces += _board.shot.bounces.length;
      } else {
        _misses++;
      }
    });
    right ? run.feel.right() : run.feel.wrong();
    _timer = run.clock.schedule(
      Duration(milliseconds: right ? 750 : 1500),
      _next,
    );
  }

  void _next() {
    final won = _number >= RicochetRound.count && _misses < _lives;
    if (!won && _misses < _lives) {
      setState(_serve);
      return;
    }
    run.finish(
      GameOutcome(
        won: won,
        score: _score,
        performance: _correct / RicochetRound.count,
        headline: _correct == RicochetRound.count
            ? 'Ten out of ten'
            : won
            ? 'Good eye'
            : 'Out of misses',
        facts: [
          ('Called', '$_correct of $_number'),
          ('Bounces followed', '$_bounces'),
        ],
        metrics: {'correct': _correct, 'bounces': _bounces},
      ),
    );
  }

  String get _prompt => switch (_phase) {
    _Phase.study => 'Remember the mirrors',
    _Phase.aim => 'Where does it come out?',
    _Phase.flight => _picked == null ? "Time's up" : 'Watch it go',
    _Phase.verdict =>
      _picked == _board.shot.exit ? 'Right, +$_gained' : 'It came out here',
  };

  @override
  Widget build(BuildContext context) {
    final waiting = _phase == _Phase.study || _phase == _Phase.aim;
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Shot', '$_number/${RicochetRound.count}'),
        Figure('Score', '$_score'),
        Lives(left: _lives - _misses),
      ],
      prompt: Column(
        children: [
          Semantics(
            liveRegion: true,
            child: Text(_prompt, style: ArenaType.prompt),
          ),
          const SizedBox(height: 14),
          TimeLine(
            key: ValueKey((_number, _phase == _Phase.study)),
            clock: run.clock,
            from: _phaseStart,
            length: _phase == _Phase.study ? _round.study! : _round.limit,
            color: _phase == _Phase.study
                ? context.arena.ink
                : ricochet.court.paint,
            active: waiting,
          ),
        ],
      ),
      board: RicochetBoardView(
        board: _board,
        court: ricochet.court,
        flight: _flight.value,
        picked: _picked,
        mirrorsVisible: _round.study == null || _phase != _Phase.aim,
        revealed: _phase == _Phase.verdict,
        onGate: _phase == _Phase.aim ? _call : null,
      ),
    );
  }
}
