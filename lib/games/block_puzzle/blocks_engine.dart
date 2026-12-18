import 'dart:math';

import '../game_definition.dart';

typedef Spot = (int x, int y);

class Piece {
  Piece(this.spots)
    : width = spots.map((s) => s.$1).reduce(max) + 1,
      height = spots.map((s) => s.$2).reduce(max) + 1;

  /// Reads a drawing such as `['##', '#.']`.
  factory Piece.drawn(List<String> rows) => Piece([
    for (final (y, row) in rows.indexed)
      for (var x = 0; x < row.length; x++)
        if (row[x] == '#') (x, y),
  ]);

  final List<Spot> spots;
  final int width;
  final int height;

  Piece get turned => Piece([for (final (x, y) in spots) (height - 1 - y, x)]);
}

const _small = [
  ['#'],
  ['##'],
  ['##', '#.'],
  ['###'],
];
const _middling = [
  ['##', '##'],
  ['###', '#..'],
  ['###', '..#'],
  ['###', '.#.'],
  ['##.', '.##'],
  ['.##', '##.'],
  ['####'],
];
const _large = [
  ['#####'],
  ['###', '###'],
  ['###', '#..', '#..'],
  ['###', '###', '###'],
];

class Placement {
  const Placement(this.cleared, this.points);

  /// Cells emptied by full lines.
  final Set<int> cleared;
  final int points;
}

/// Place three pieces at a time on an eight by eight court. Every hand is
/// checked to be placeable in some order, so running out of room is always a
/// matter of play and never of luck.
class BlocksGame {
  BlocksGame(this.difficulty, this.seed) {
    _deal();
  }

  BlocksGame.fromJson(this.difficulty, this.seed, Map<String, dynamic> json) {
    cells.setAll(0, (json['cells'] as List).cast<bool>());
    hand = [
      for (final p in json['hand'] as List)
        p == null
            ? null
            : Piece([
                for (final s in p as List) ((s as List)[0] as int, s[1] as int),
              ]),
    ];
    score = json['score'] as int;
    lines = json['lines'] as int;
    chain = json['chain'] as int;
    bestClear = json['bestClear'] as int;
    _dealt = json['dealt'] as int;
  }

  static const side = 8;

  final Difficulty difficulty;
  final int seed;
  final List<bool> cells = List.filled(side * side, false);
  List<Piece?> hand = [];
  int score = 0;
  int lines = 0;

  /// Placements in a row that cleared something.
  int chain = 0;
  int bestClear = 0;
  int _dealt = 0;

  int get target => const [8, 15, 22, 30][difficulty.index];
  bool get won => lines >= target;
  bool get isStuck =>
      !won && hand.nonNulls.every((p) => !_fitsAnywhere(cells, p));

  /// Full marks for clearing lines in bunches; half for one at a time.
  double get performance => won
      ? (0.5 + 0.5 * (score / (target * 22))).clamp(0.5, 1.0)
      : 0.45 * lines / target;

  static bool _fits(List<bool> board, Piece p, int x, int y) {
    if (x < 0 || y < 0 || x + p.width > side || y + p.height > side) {
      return false;
    }
    for (final (dx, dy) in p.spots) {
      if (board[(y + dy) * side + x + dx]) return false;
    }
    return true;
  }

  static bool _fitsAnywhere(List<bool> board, Piece p) {
    for (var y = 0; y <= side - p.height; y++) {
      for (var x = 0; x <= side - p.width; x++) {
        if (_fits(board, p, x, y)) return true;
      }
    }
    return false;
  }

  bool fits(int slot, int x, int y) =>
      hand[slot] != null && _fits(cells, hand[slot]!, x, y);

  bool hasRoomFor(int slot) =>
      hand[slot] != null && _fitsAnywhere(cells, hand[slot]!);

  static Set<int> _full(List<bool> board) => {
    for (var i = 0; i < side; i++) ...[
      if ([for (var x = 0; x < side; x++) board[i * side + x]].every((c) => c))
        for (var x = 0; x < side; x++) i * side + x,
      if ([for (var y = 0; y < side; y++) board[y * side + i]].every((c) => c))
        for (var y = 0; y < side; y++) y * side + i,
    ],
  };

  static int _lineCount(List<bool> board) {
    var n = 0;
    for (var i = 0; i < side; i++) {
      if ([
        for (var x = 0; x < side; x++) x,
      ].every((x) => board[i * side + x])) {
        n++;
      }
      if ([
        for (var y = 0; y < side; y++) y,
      ].every((y) => board[y * side + i])) {
        n++;
      }
    }
    return n;
  }

  Placement? place(int slot, int x, int y) {
    if (!fits(slot, x, y)) return null;
    final piece = hand[slot]!;
    for (final (dx, dy) in piece.spots) {
      cells[(y + dy) * side + x + dx] = true;
    }
    final count = _lineCount(cells);
    final cleared = _full(cells);
    for (final c in cleared) {
      cells[c] = false;
    }
    chain = count == 0 ? 0 : chain + 1;
    lines += count;
    bestClear = max(bestClear, count);
    // One line 10, two 30, three 60: patience pays.
    final points =
        piece.spots.length +
        5 * count * (count + 1) +
        (chain > 1 ? 5 * (chain - 1) : 0);
    score += points;
    hand[slot] = null;
    if (!won && hand.every((p) => p == null)) _deal();
    return Placement(cleared, points);
  }

  void _deal() {
    final random = Random(seed ^ (_dealt++ * 104729));
    for (var attempt = 0; attempt < 60; attempt++) {
      final pieces = [for (var i = 0; i < 3; i++) _draw(random)];
      if (_playable(cells, pieces, [0])) {
        hand = [...pieces];
        return;
      }
    }
    // Full lines always clear, so at least eight squares are free.
    hand = [for (var i = 0; i < 3; i++) Piece.drawn(_small.first)];
  }

  Piece _draw(Random random) {
    final large = const [10, 20, 28, 36][difficulty.index];
    final small = const [40, 28, 20, 14][difficulty.index];
    final roll = random.nextInt(100);
    final bag = roll < large
        ? _large
        : roll < large + small
        ? _small
        : _middling;
    var piece = Piece.drawn(bag[random.nextInt(bag.length)]);
    for (var i = random.nextInt(4); i > 0; i--) {
      piece = piece.turned;
    }
    return piece;
  }

  /// Whether the pieces go down in some order. Gives up, and says no, after
  /// a fixed amount of looking.
  static bool _playable(List<bool> board, List<Piece> pieces, List<int> steps) {
    if (pieces.isEmpty) return true;
    for (final (i, p) in pieces.indexed) {
      for (var y = 0; y <= side - p.height; y++) {
        for (var x = 0; x <= side - p.width; x++) {
          if (++steps[0] > 4000) return false;
          if (!_fits(board, p, x, y)) continue;
          final next = List.of(board);
          for (final (dx, dy) in p.spots) {
            next[(y + dy) * side + x + dx] = true;
          }
          for (final c in _full(next)) {
            next[c] = false;
          }
          if (_playable(next, List.of(pieces)..removeAt(i), steps)) return true;
        }
      }
    }
    return false;
  }

  Map<String, dynamic> toJson() => {
    'cells': cells,
    'hand': [
      for (final p in hand)
        p == null
            ? null
            : [
                for (final (x, y) in p.spots) [x, y],
              ],
    ],
    'score': score,
    'lines': lines,
    'chain': chain,
    'bestClear': bestClear,
    'dealt': _dealt,
  };
}
