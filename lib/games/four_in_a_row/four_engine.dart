import 'dart:math';

import '../game_definition.dart';

/// 1 is the player, -1 the opponent, 0 empty. Row 0 is the top.
class FourBoard {
  FourBoard() : cells = List.filled(columns * rows, 0);
  FourBoard.of(List<int> cells) : cells = List.of(cells);

  factory FourBoard.replay(List<int> moves) {
    final board = FourBoard();
    for (final (i, m) in moves.indexed) {
      board.drop(m, i.isEven ? 1 : -1);
    }
    return board;
  }

  static const columns = 7;
  static const rows = 6;

  final List<int> cells;

  bool canDrop(int column) => cells[column] == 0;
  bool get isFull => Iterable.generate(columns).every((c) => cells[c] != 0);

  /// Returns the cell the disc lands in.
  int drop(int column, int side) {
    var cell = (rows - 1) * columns + column;
    while (cells[cell] != 0) {
      cell -= columns;
    }
    cells[cell] = side;
    return cell;
  }

  static final List<List<int>> lines = [
    for (var y = 0; y < rows; y++)
      for (var x = 0; x < columns; x++)
        for (final (dx, dy) in const [(1, 0), (0, 1), (1, 1), (-1, 1)])
          if (x + dx * 3 >= 0 && x + dx * 3 < columns && y + dy * 3 < rows)
            [for (var i = 0; i < 4; i++) (y + dy * i) * columns + x + dx * i],
  ];

  List<int>? get winningLine {
    for (final l in lines) {
      final s = cells[l[0]];
      if (s != 0 && cells[l[1]] == s && cells[l[2]] == s && cells[l[3]] == s) {
        return l;
      }
    }
    return null;
  }

  /// From the point of view of [side].
  int value(int side) {
    var total = 0;
    for (final l in lines) {
      final sum = cells[l[0]] + cells[l[1]] + cells[l[2]] + cells[l[3]];
      var used = 0;
      for (final c in l) {
        if (cells[c] != 0) used++;
      }
      if (sum.abs() != used) continue; // Mixed, so worth nothing.
      total += sum.sign * const [0, 1, 6, 30, 100000][used];
    }
    for (var y = 0; y < rows; y++) {
      total += cells[y * columns + 3] * 3;
    }
    return total * side;
  }
}

const _order = [3, 2, 4, 1, 5, 0, 6];

int _search(FourBoard b, int side, int depth, int alpha, int beta) {
  if (b.winningLine != null) return -1000000 - depth;
  if (b.isFull) return 0;
  if (depth == 0) return b.value(side);
  var best = -1 << 40;
  for (final c in _order) {
    if (!b.canDrop(c)) continue;
    final cell = b.drop(c, side);
    final v = -_search(b, -side, depth - 1, -beta, -alpha);
    b.cells[cell] = 0;
    if (v > best) best = v;
    if (best > alpha) alpha = best;
    if (alpha >= beta) break;
  }
  return best;
}

/// The opponent's reply. Takes one record so it can run on an isolate.
int fourReply((List<int> moves, Difficulty difficulty, int seed) request) {
  final (moves, difficulty, seed) = request;
  final board = FourBoard.replay(moves);
  final random = Random(seed ^ moves.length * 7919);
  final depth = const [1, 3, 5, 7][difficulty.index];
  // Easy now and then plays the first thing that comes to mind.
  final open = [
    for (final c in _order)
      if (board.canDrop(c)) c,
  ];
  if (difficulty == Difficulty.easy && random.nextInt(4) == 0) {
    return open[random.nextInt(open.length)];
  }
  var best = -1 << 40;
  var picks = <int>[];
  for (final c in open) {
    final cell = board.drop(c, -1);
    final v = -_search(board, 1, depth - 1, -(1 << 40), 1 << 40);
    board.cells[cell] = 0;
    if (v > best) {
      best = v;
      picks = [c];
    } else if (v == best) {
      picks.add(c);
    }
  }
  return picks[random.nextInt(picks.length)];
}

/// One match. You move first, so an odd number of moves is the opponent's
/// turn.
class FourGame {
  FourGame([List<int>? moves, this.takeBacks = 2]) : moves = moves ?? [];

  final List<int> moves;
  int takeBacks;

  FourBoard get board => FourBoard.replay(moves);
  bool get yourTurn => moves.length.isEven;
  List<int>? get line => board.winningLine;
  bool get isOver => line != null || board.isFull;

  /// 1 if you won, -1 if you lost, 0 if nobody has.
  int get winner => switch (line) {
    final l? => board.cells[l.first],
    null => 0,
  };

  /// Where the last disc came to rest.
  int? get last {
    if (moves.isEmpty) return null;
    final column = moves.last;
    var cell = column;
    final cells = board.cells;
    while (cells[cell] == 0) {
      cell += FourBoard.columns;
    }
    return cell;
  }

  bool play(int column) {
    if (isOver || !board.canDrop(column)) return false;
    moves.add(column);
    return true;
  }

  bool get canTakeBack =>
      takeBacks > 0 && yourTurn && moves.length >= 2 && !isOver;

  void takeBack() {
    moves.length -= 2;
    takeBacks--;
  }

  double get performance {
    if (winner < 0) return 0.25 * moves.length / 42;
    if (winner == 0) return 0.45;
    final mine = (moves.length + 1) ~/ 2;
    return (1.1 - 0.025 * (mine - 4) - 0.1 * (2 - takeBacks)).clamp(0.5, 1.0);
  }

  Map<String, dynamic> toJson() => {'moves': moves, 'takeBacks': takeBacks};
}
