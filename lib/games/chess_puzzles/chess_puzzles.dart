import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../game_definition.dart';
import '../shell/game_run.dart';
import '../shell/game_scaffold.dart';
import 'chess_engine.dart';
import 'piece_painter.dart';
import 'puzzle_set.dart';

final chessPuzzles = GameDefinition(
  id: 'chess',
  name: 'Chess Puzzles',
  category: GameCategory.strategy,
  skill: 'Calculation',
  tagline: 'Find the mate that cannot be stopped',
  rules: const [
    'Five positions. Tap a piece, then where it goes. Your opponent always '
        'defends as well as possible.',
    'Only moves that force mate count. Three wrong moves and the game is '
        'over. Pawns become queens when they reach the far side.',
  ],
  difficultyNotes: const {
    Difficulty.easy: 'Mate in one',
    Difficulty.medium: 'Two mates in one, then three in two',
    Difficulty.hard: 'Mate in two',
    Difficulty.master: 'Mate in two, starting with a quiet move',
  },
  court: CourtPaints.grass(_art),
  build: ChessScreen.new,
);

CourtArt _art(double s) {
  final m = s * 0.16;
  final t = (s - m * 2) / 4;
  return CourtArt(
    lines: [Path()..addRect(Rect.fromLTWH(m, m, t * 4, t * 4))],
    fills: [
      for (var y = 0; y < 4; y++)
        for (var x = 0; x < 4; x++)
          if ((x + y).isOdd)
            Path()..addRect(Rect.fromLTWH(m + t * x, m + t * y, t, t)),
    ],
    ball: Offset(m + t * 2.5, m + t * 1.5 - t),
  );
}

class ChessTask {
  const ChessTask(this.fen, this.moves);
  final String fen;
  final int moves;
}

List<ChessTask> chessTasks(Difficulty difficulty, int seed) {
  final random = Random(seed);
  List<ChessTask> some(List<String> from, int moves, int count) => [
    for (final fen in (List.of(from)..shuffle(random)).take(count))
      ChessTask(fen, moves),
  ];
  return switch (difficulty) {
    Difficulty.easy => some(matesInOne, 1, 5),
    Difficulty.medium => [...some(matesInOne, 1, 2), ...some(matesInTwo, 2, 3)],
    Difficulty.hard => some(matesInTwo, 2, 5),
    Difficulty.master => some(quietMates, 2, 5),
  };
}

enum _Phase { play, reply, wrong, solved }

class ChessScreen extends StatefulWidget {
  const ChessScreen(this.run, {super.key});
  final GameRun run;

  @override
  State<ChessScreen> createState() => _ChessScreenState();
}

class _ChessScreenState extends State<ChessScreen> {
  static const _lives = 3;

  late final List<ChessTask> _tasks = chessTasks(
    widget.run.difficulty,
    widget.run.seed,
  );
  int _index = 0;
  int _misses = 0;
  int _solved = 0;
  int _clean = 0;
  int _hints = 0;
  int _score = 0;
  bool _spotless = true;
  bool _helped = false;
  Duration _began = Duration.zero;

  late ChessPosition _position;
  late int _movesLeft;
  late bool _playerWhite;
  ChessMove? _last;
  int? _from;
  int? _hintSquare;
  _Phase _phase = _Phase.play;
  ClockTimer? _timer;

  GameRun get run => widget.run;

  @override
  void initState() {
    super.initState();
    _setUp();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _setUp() {
    final task = _tasks[_index];
    _position = ChessPosition.parse(task.fen);
    _movesLeft = task.moves;
    _playerWhite = _position.white;
    _last = null;
    _from = null;
    _hintSquare = null;
    _spotless = true;
    _helped = false;
    _began = run.clock.elapsed;
    _phase = _Phase.play;
  }

  void _after(int ms, VoidCallback next) => _timer = run.clock.schedule(
    Duration(milliseconds: ms),
    () => setState(next),
  );

  void _tap(int square) {
    if (_phase != _Phase.play) return;
    final man = _position.board[square];
    final own = man != 0 && (man > 0) == _playerWhite;
    if (own) {
      run.feel.tap();
      setState(() => _from = _from == square ? null : square);
      return;
    }
    final from = _from;
    if (from == null) return;
    // Queens come first among promotions.
    final move = _position.legalMoves
        .where((m) => m.from == from && m.to == square)
        .firstOrNull;
    if (move == null) {
      setState(() => _from = null);
      return;
    }
    _play(move);
  }

  void _play(ChessMove move) {
    final before = _position;
    final good = before.forcesMate(move, _movesLeft);
    setState(() {
      _position = before.play(move);
      _last = move;
      _from = null;
      _hintSquare = null;
    });
    if (!good) {
      run.feel.wrong();
      setState(() {
        _misses++;
        _spotless = false;
        _phase = _Phase.wrong;
      });
      _after(1300, () {
        if (_misses >= _lives) {
          _finish();
          return;
        }
        _position = before;
        _last = null;
        _phase = _Phase.play;
      });
      return;
    }
    if (_position.isMate) {
      run.feel.right();
      final seconds = (run.clock.elapsed - _began).inSeconds;
      final quick = (1 - seconds / 120).clamp(0.0, 1.0);
      var points = 100 * (run.difficulty.index + 1) + (100 * quick).round();
      if (_helped) points ~/= 2;
      if (!_spotless) points = points * 3 ~/ 4;
      setState(() {
        _solved++;
        if (_spotless && !_helped) _clean++;
        _score += points;
        _phase = _Phase.solved;
      });
      _after(1300, () {
        if (++_index >= _tasks.length) {
          _index = _tasks.length - 1;
          _finish();
        } else {
          _setUp();
        }
      });
      return;
    }
    run.feel.bounce();
    _movesLeft--;
    setState(() => _phase = _Phase.reply);
    _after(650, () {
      final reply = _position.toughestReply()!;
      _position = _position.play(reply);
      _last = reply;
      _phase = _Phase.play;
      run.feel.bounce();
    });
  }

  void _hint() {
    final key = _position.keys(_movesLeft).first;
    run.feel.tap();
    setState(() {
      if (!_helped) _hints++;
      _helped = true;
      _hintSquare = key.from;
      _from = key.from;
    });
  }

  void _finish() {
    final won = _misses < _lives;
    run.finish(
      GameOutcome(
        won: won,
        score: _score,
        performance: (_solved / _tasks.length - 0.1 * _misses - 0.08 * _hints)
            .clamp(0.0, 1.0)
            .toDouble(),
        headline: !won
            ? 'Out of chances'
            : _clean == _tasks.length
            ? 'Flawless'
            : 'Checkmate',
        facts: [
          ('Solved', '$_solved of ${_tasks.length}'),
          ('Wrong moves', '$_misses'),
          ('Hints', '$_hints'),
        ],
        metrics: {'solved': _solved, 'clean': _clean},
      ),
    );
  }

  String get _prompt => switch (_phase) {
    _Phase.play =>
      '${_playerWhite ? 'White' : 'Black'} to move, mate in $_movesLeft',
    _Phase.reply => 'Good. Now the reply',
    _Phase.wrong => 'That lets the king off',
    _Phase.solved => 'Checkmate',
  };

  @override
  Widget build(BuildContext context) {
    final targets = _from == null
        ? const <int>{}
        : {
            for (final m in _position.legalMoves)
              if (m.from == _from) m.to,
          };
    return GameScaffold(
      run: run,
      scoreboard: [
        Figure('Puzzle', '${_index + 1}/${_tasks.length}'),
        Figure('Score', '$_score'),
        Lives(left: _lives - _misses),
      ],
      prompt: Semantics(
        liveRegion: true,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(_prompt, style: ArenaType.prompt),
        ),
      ),
      board: AspectRatio(
        aspectRatio: 1,
        child: ChessBoard(
          position: _position,
          flipped: !_playerWhite,
          from: _from,
          targets: targets,
          last: _last,
          hint: _hintSquare,
          wrong: _phase == _Phase.wrong,
          onTap: _tap,
        ),
      ),
      controls: Row(
        children: [
          GameTool(
            Icons.lightbulb_outline_rounded,
            'Which piece?',
            onTap: _phase == _Phase.play ? _hint : null,
          ),
        ],
      ),
    );
  }
}

class ChessBoard extends StatelessWidget {
  const ChessBoard({
    super.key,
    required this.position,
    required this.flipped,
    required this.from,
    required this.targets,
    required this.last,
    required this.hint,
    required this.wrong,
    required this.onTap,
  });

  final ChessPosition position;

  /// Seen from Black's side.
  final bool flipped;
  final int? from;
  final Set<int> targets;
  final ChessMove? last;
  final int? hint;
  final bool wrong;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(8),
    decoration: BoxDecoration(
      color: chessPuzzles.court.surround,
      borderRadius: BorderRadius.circular(6),
    ),
    child: Column(
      children: [
        for (var y = 0; y < 8; y++)
          Expanded(
            child: Row(
              children: [
                for (var x = 0; x < 8; x++)
                  Expanded(
                    child: _square(
                      context,
                      flipped ? 63 - y * 8 - x : y * 8 + x,
                    ),
                  ),
              ],
            ),
          ),
      ],
    ),
  );

  Widget _square(BuildContext context, int at) {
    final c = context.arena;
    final man = position.board[at];
    final light = (at % 8 + at ~/ 8).isEven;
    final moved = last != null && (last!.from == at || last!.to == at);
    final base = light ? const Color(0xFFD9E5C4) : const Color(0xFF6E9A45);
    final color = moved && wrong
        ? const Color(0xFFE08A80)
        : at == from || at == hint
        ? c.ball
        : moved
        ? Color.lerp(base, c.ball, 0.5)!
        : base;
    final name = man == 0
        ? 'empty'
        : '${man > 0 ? 'white' : 'black'} ${Man.names[man.abs()]}';
    return Semantics(
      button: true,
      selected: at == from,
      excludeSemantics: true,
      label:
          '${squareName(at)}, $name${targets.contains(at) ? ', can move here' : ''}',
      onTap: () => onTap(at),
      child: GestureDetector(
        key: ValueKey('square-${squareName(at)}'),
        behavior: HitTestBehavior.opaque,
        onTap: () => onTap(at),
        child: ColoredBox(
          color: color,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (man != 0)
                Padding(
                  padding: const EdgeInsets.all(1.5),
                  child: ChessPiece(man),
                ),
              if (targets.contains(at))
                man == 0
                    ? FractionallySizedBox(
                        widthFactor: 0.3,
                        heightFactor: 0.3,
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: const Color(
                              0xFF16260A,
                            ).withValues(alpha: 0.5),
                          ),
                        ),
                      )
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          border: Border.all(
                            color: const Color(0xFF16260A),
                            width: 3,
                          ),
                        ),
                      ),
            ],
          ),
        ),
      ),
    );
  }
}
