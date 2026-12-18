import 'dart:math';
import 'dart:typed_data';

import '../game_definition.dart';

/// The lines and boxes of one board. Horizontal lines are numbered first,
/// row by row, then the vertical ones.
class BoxBoard {
  BoxBoard(this.columns, this.rows)
    : drawn = List.filled(linesOn(columns, rows), 0),
      owner = List.filled(columns * rows, 0);

  factory BoxBoard.replay(int columns, int rows, List<int> moves) {
    final board = BoxBoard(columns, rows);
    moves.forEach(board.draw);
    return board;
  }

  /// How many lines a board has.
  static int linesOn(int columns, int rows) =>
      (rows + 1) * columns + rows * (columns + 1);

  final int columns;
  final int rows;

  /// Who drew each line and who owns each box: 1 you, -1 them, 0 nobody.
  final List<int> drawn;
  final List<int> owner;
  int turn = 1;

  int get _across => (rows + 1) * columns;
  bool isAcross(int line) => line < _across;

  /// Where a line starts, counted in dots.
  (int x, int y) startOf(int line) => isAcross(line)
      ? (line % columns, line ~/ columns)
      : ((line - _across) % (columns + 1), (line - _across) ~/ (columns + 1));

  List<int> sidesOf(int box) {
    final (x, y) = (box % columns, box ~/ columns);
    final left = _across + y * (columns + 1) + x;
    return [box, box + columns, left, left + 1];
  }

  List<int> boxesBy(int line) {
    final (x, y) = startOf(line);
    return [
      if (isAcross(line)) ...[
        if (y > 0) (y - 1) * columns + x,
        if (y < rows) y * columns + x,
      ] else ...[
        if (x > 0) y * columns + x - 1,
        if (x < columns) y * columns + x,
      ],
    ];
  }

  int missing(int box) => sidesOf(box).where((l) => drawn[l] == 0).length;
  Iterable<int> get open sync* {
    for (var l = 0; l < drawn.length; l++) {
      if (drawn[l] == 0) yield l;
    }
  }

  bool get isFull => !drawn.contains(0);
  int count(int side) => owner.where((o) => o == side).length;

  /// Draws a line for whoever's turn it is. Closing a box earns another go.
  int draw(int line) {
    drawn[line] = turn;
    var closed = 0;
    for (final b in boxesBy(line)) {
      if (missing(b) == 0) {
        owner[b] = turn;
        closed++;
      }
    }
    if (closed == 0) turn = -turn;
    return closed;
  }
}

/// Plays for both sides from here on; returns the best reachable lead for
/// the side to move, with the line that gets it. Exact, so only for endings.
(int lead, int line) _ending(BoxBoard board) {
  final lines = board.open.toList();
  final index = {for (final (i, l) in lines.indexed) l: i};
  // Each box as the set of its lines still to draw.
  final boxes = [
    for (final l in lines)
      [
        for (final b in board.boxesBy(l))
          board
              .sidesOf(b)
              .where(index.containsKey)
              .fold(0, (m, s) => m | 1 << index[s]!),
      ],
  ];
  const unknown = -128;
  final known = Int8List(1 << lines.length)
    ..fillRange(0, 1 << lines.length, unknown);
  var choice = 0;
  int best(int left, {bool top = false}) {
    if (left == 0) return 0;
    if (!top && known[left] != unknown) return known[left];
    var most = -127;
    for (var i = 0; i < lines.length; i++) {
      if (left & 1 << i == 0) continue;
      final rest = left & ~(1 << i);
      var closed = 0;
      for (final b in boxes[i]) {
        if (b & rest == 0) closed++;
      }
      final v = closed > 0 ? closed + best(rest) : -best(rest);
      if (v > most) {
        most = v;
        if (top) choice = i;
      }
    }
    return known[left] = most;
  }

  final lead = best((1 << lines.length) - 1, top: true);
  return (lead, lines[choice]);
}

/// How many boxes the next player could take in one go after [line].
int _givenAway(BoxBoard board, List<int> moves, int line) {
  final after = BoxBoard.replay(board.columns, board.rows, [...moves, line]);
  final side = after.turn;
  final before = after.count(side);
  while (true) {
    final next = after.open
        .where((l) => after.boxesBy(l).any((b) => after.missing(b) == 1))
        .firstOrNull;
    if (next == null || after.turn != side) break;
    after.draw(next);
  }
  return after.count(side) - before;
}

/// The opponent's next line. Takes one record so it can run on an isolate.
int boxesReply(
  (int columns, int rows, List<int> moves, Difficulty difficulty, int seed)
  request,
) {
  final (columns, rows, moves, difficulty, seed) = request;
  final board = BoxBoard.replay(columns, rows, moves);
  final random = Random(seed ^ moves.length * 7919);
  final open = board.open.toList()..shuffle(random);

  // Easy sometimes just draws a line somewhere.
  if (difficulty == Difficulty.easy && random.nextInt(3) == 0) {
    return open.first;
  }
  final foresight = const [0, 0, 11, 17][difficulty.index];
  if (open.length <= foresight) return _ending(board).$2;

  final closing = open.where(
    (l) => board.boxesBy(l).any((b) => board.missing(b) == 1),
  );
  if (closing.isNotEmpty) return closing.first;
  final safe = open.where(
    (l) => board.boxesBy(l).every((b) => board.missing(b) != 2),
  );
  if (safe.isNotEmpty) return safe.first;
  if (difficulty.index < Difficulty.hard.index) return open.first;
  // Nothing is safe, so give away as little as possible.
  return [
    for (final l in open) (_givenAway(board, moves, l), l),
  ].reduce((a, b) => b.$1 < a.$1 ? b : a).$2;
}

/// One match. You draw first.
class BoxesGame {
  BoxesGame(Difficulty difficulty, [List<int>? moves])
    : columns = const [3, 3, 5, 5][difficulty.index],
      rows = const [3, 5, 5, 5][difficulty.index],
      moves = moves ?? [];

  final int columns;
  final int rows;
  final List<int> moves;

  // An odd number of boxes, so there is always a winner.
  BoxBoard get board => BoxBoard.replay(columns, rows, moves);

  /// Returns how many boxes it closed, or null if the line is taken.
  int? play(int line) {
    final now = board;
    if (now.drawn[line] != 0) return null;
    moves.add(line);
    return now.draw(line);
  }

  static double performance(BoxBoard end) {
    final share = end.count(1) / end.owner.length;
    return (share > 0.5 ? 0.45 + (share - 0.5) * 1.8 : share * 0.7).clamp(
      0.0,
      1.0,
    );
  }
}
