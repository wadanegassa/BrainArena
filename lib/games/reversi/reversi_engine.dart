import 'dart:math';

import '../game_definition.dart';

/// 1 is the player, -1 the opponent, 0 empty.
class ReversiBoard {
  ReversiBoard() : cells = List.filled(64, 0) {
    cells[27] = cells[36] = -1;
    cells[28] = cells[35] = 1;
  }
  ReversiBoard.of(List<int> cells) : cells = List.of(cells);

  final List<int> cells;

  static const _ways = [
    (1, 0), (-1, 0), (0, 1), (0, -1), //
    (1, 1), (1, -1), (-1, 1), (-1, -1),
  ];

  /// Discs turned by playing at [at]; empty if the move is not allowed.
  List<int> flips(int at, int side) {
    if (cells[at] != 0) return const [];
    final out = <int>[];
    for (final (dx, dy) in _ways) {
      var (x, y) = (at % 8 + dx, at ~/ 8 + dy);
      final run = <int>[];
      while (x >= 0 && y >= 0 && x < 8 && y < 8 && cells[y * 8 + x] == -side) {
        run.add(y * 8 + x);
        x += dx;
        y += dy;
      }
      if (run.isNotEmpty &&
          x >= 0 &&
          y >= 0 &&
          x < 8 &&
          y < 8 &&
          cells[y * 8 + x] == side) {
        out.addAll(run);
      }
    }
    return out;
  }

  List<int> moves(int side) => [
    for (var i = 0; i < 64; i++)
      if (flips(i, side).isNotEmpty) i,
  ];

  List<int> play(int at, int side) {
    final turned = flips(at, side);
    cells[at] = side;
    for (final c in turned) {
      cells[c] = side;
    }
    return turned;
  }

  int count(int side) => cells.where((c) => c == side).length;
  bool get isOver => moves(1).isEmpty && moves(-1).isEmpty;

  // Corners are for keeps; the squares beside them give corners away.
  static const _weights = [
    100, -25, 12, 6, 6, 12, -25, 100, //
    -25, -45, -3, -3, -3, -3, -45, -25,
    12, -3, 4, 2, 2, 4, -3, 12,
    6, -3, 2, 1, 1, 2, -3, 6,
    6, -3, 2, 1, 1, 2, -3, 6,
    12, -3, 4, 2, 2, 4, -3, 12,
    -25, -45, -3, -3, -3, -3, -45, -25,
    100, -25, 12, 6, 6, 12, -25, 100,
  ];

  int value(int side) {
    var total = 0;
    var empty = 0;
    for (var i = 0; i < 64; i++) {
      total += cells[i] * _weights[i];
      if (cells[i] == 0) empty++;
    }
    final lead = count(side) - count(-side);
    if (empty == 0) return lead * 1000;
    return total * side +
        4 * (moves(side).length - moves(-side).length) +
        (empty < 12 ? lead * 4 : 0);
  }
}

int _search(ReversiBoard b, int side, int depth, int alpha, int beta) {
  final moves = b.moves(side);
  if (moves.isEmpty) {
    if (b.moves(-side).isEmpty) {
      return (b.count(side) - b.count(-side)) * 1000;
    }
    return depth == 0
        ? b.value(side)
        : -_search(b, -side, depth - 1, -beta, -alpha);
  }
  if (depth == 0) return b.value(side);
  var best = -1 << 40;
  for (final m in moves) {
    final next = ReversiBoard.of(b.cells)..play(m, side);
    final v = -_search(next, -side, depth - 1, -beta, -alpha);
    if (v > best) best = v;
    if (best > alpha) alpha = best;
    if (alpha >= beta) break;
  }
  return best;
}

/// The opponent's move, or -1 to pass.
int reversiReply((List<int> cells, Difficulty difficulty, int seed) request) {
  final (cells, difficulty, seed) = request;
  final board = ReversiBoard.of(cells);
  final moves = board.moves(-1);
  if (moves.isEmpty) return -1;
  final random = Random(seed ^ board.cells.where((c) => c != 0).length * 7919);
  if (difficulty == Difficulty.easy) {
    // Grabs the most discs, the beginner's mistake.
    moves.shuffle(random);
    return moves.reduce(
      (a, b) => board.flips(b, -1).length > board.flips(a, -1).length ? b : a,
    );
  }
  final depth = const [0, 1, 3, 4][difficulty.index];
  var best = -1 << 40;
  var pick = moves.first;
  for (final m in moves..shuffle(random)) {
    final next = ReversiBoard.of(board.cells)..play(m, -1);
    final v = -_search(next, 1, depth - 1, -(1 << 40), 1 << 40);
    if (v > best) {
      best = v;
      pick = m;
    }
  }
  return pick;
}

/// One match. Passes are worked out by replaying, never stored.
class ReversiGame {
  ReversiGame([List<int>? moves, this.takeBacks = 2]) : moves = moves ?? [] {
    _replay();
  }

  final List<int> moves;
  int takeBacks;
  late ReversiBoard board;

  /// Whose move it is: 1 is you. Meaningless once [isOver].
  late int turn;

  /// Moves that were yours, as indices into [moves].
  final List<int> _mine = [];

  /// Set when the side that should have moved could not.
  int passed = 0;

  void _replay() {
    board = ReversiBoard();
    turn = 1;
    passed = 0;
    _mine.clear();
    for (final (i, m) in moves.indexed) {
      _apply(m, i);
    }
  }

  void _apply(int at, int index) {
    if (turn == 1) _mine.add(index);
    board.play(at, turn);
    turn = -turn;
    passed = 0;
    if (board.moves(turn).isEmpty && board.moves(-turn).isNotEmpty) {
      passed = turn;
      turn = -turn;
    }
  }

  bool get isOver => board.isOver;
  bool get yourTurn => !isOver && turn == 1;
  int get mine => board.count(1);
  int get theirs => board.count(-1);
  bool get won => isOver && mine > theirs;

  bool play(int at) {
    if (isOver || board.flips(at, turn).isEmpty) return false;
    moves.add(at);
    _apply(at, moves.length - 1);
    return true;
  }

  bool get canTakeBack => takeBacks > 0 && yourTurn && _mine.isNotEmpty;

  void takeBack() {
    moves.length = _mine.last;
    takeBacks--;
    _replay();
  }

  double get performance {
    if (won) {
      final margin = ((mine - theirs) / 24).clamp(0.0, 1.0);
      return 0.65 + 0.35 * margin - 0.1 * (2 - takeBacks);
    }
    return mine == theirs ? 0.45 : 0.35 * mine / 32;
  }

  Map<String, dynamic> toJson() => {'moves': moves, 'takeBacks': takeBacks};
}
