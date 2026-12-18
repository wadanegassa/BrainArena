import 'dart:typed_data';

/// Piece codes; black pieces are negative.
abstract final class Man {
  static const pawn = 1;
  static const knight = 2;
  static const bishop = 3;
  static const rook = 4;
  static const queen = 5;
  static const king = 6;
  static const names = [
    '',
    'pawn',
    'knight',
    'bishop',
    'rook',
    'queen',
    'king',
  ];
}

class ChessMove {
  const ChessMove(this.from, this.to, [this.promotion = 0]);
  final int from;
  final int to;
  final int promotion;

  @override
  bool operator ==(Object other) =>
      other is ChessMove &&
      other.from == from &&
      other.to == to &&
      other.promotion == promotion;

  @override
  int get hashCode => Object.hash(from, to, promotion);

  @override
  String toString() => '${squareName(from)}${squareName(to)}';
}

/// 0 is a8, 63 is h1.
String squareName(int s) => '${'abcdefgh'[s % 8]}${8 - s ~/ 8}';

const _knight = [
  (1, 2),
  (2, 1),
  (2, -1),
  (1, -2),
  (-1, -2),
  (-2, -1),
  (-2, 1),
  (-1, 2),
];
const _straight = [(1, 0), (-1, 0), (0, 1), (0, -1)];
const _diagonal = [(1, 1), (1, -1), (-1, 1), (-1, -1)];
const _round = [..._straight, ..._diagonal];

/// A position with full rules except castling, which the puzzle set never
/// needs: no puzzle has a king and rook on their home squares.
class ChessPosition {
  ChessPosition(this.board, {required this.white, this.enPassant = -1});

  /// Reads the first fields of a FEN string.
  factory ChessPosition.parse(String fen) {
    final parts = fen.split(' ');
    final board = Int8List(64);
    var at = 0;
    for (final ch in parts[0].split('')) {
      if (ch == '/') continue;
      final skip = int.tryParse(ch);
      if (skip != null) {
        at += skip;
        continue;
      }
      final kind = ' pnbrqk'.indexOf(ch.toLowerCase());
      board[at++] = ch == ch.toLowerCase() ? -kind : kind;
    }
    return ChessPosition(board, white: parts[1] == 'w');
  }

  final Int8List board;
  final bool white;

  /// Square a pawn just skipped, or -1.
  final int enPassant;

  String toFen() {
    final out = StringBuffer();
    for (var r = 0; r < 8; r++) {
      var gap = 0;
      for (var f = 0; f < 8; f++) {
        final p = board[r * 8 + f];
        if (p == 0) {
          gap++;
          continue;
        }
        if (gap > 0) out.write(gap);
        gap = 0;
        final ch = ' pnbrqk'[p.abs()];
        out.write(p > 0 ? ch.toUpperCase() : ch);
      }
      if (gap > 0) out.write(gap);
      if (r < 7) out.write('/');
    }
    return '$out ${white ? 'w' : 'b'}';
  }

  ChessPosition play(ChessMove m) {
    final b = Int8List.fromList(board);
    final piece = b[m.from];
    b[m.from] = 0;
    b[m.to] = m.promotion == 0 ? piece : (white ? m.promotion : -m.promotion);
    var skipped = -1;
    if (piece.abs() == Man.pawn) {
      if (m.to == enPassant) b[m.to + (white ? 8 : -8)] = 0;
      if ((m.to - m.from).abs() == 16) skipped = (m.to + m.from) ~/ 2;
    }
    return ChessPosition(b, white: !white, enPassant: skipped);
  }

  bool attacked(int square, {required bool byWhite}) {
    final x = square % 8;
    final y = square ~/ 8;
    final sign = byWhite ? 1 : -1;
    int at(int fx, int fy) =>
        fx < 0 || fy < 0 || fx > 7 || fy > 7 ? 0 : board[fy * 8 + fx] * sign;
    // White pawns move towards row 0, so they attack from below.
    final py = y + (byWhite ? 1 : -1);
    if (at(x - 1, py) == Man.pawn || at(x + 1, py) == Man.pawn) return true;
    for (final (dx, dy) in _knight) {
      if (at(x + dx, y + dy) == Man.knight) return true;
    }
    for (final (dx, dy) in _round) {
      final straight = dx == 0 || dy == 0;
      var fx = x + dx;
      var fy = y + dy;
      for (var step = 1; fx >= 0 && fy >= 0 && fx < 8 && fy < 8; step++) {
        final p = board[fy * 8 + fx] * sign;
        if (p != 0) {
          if (p == Man.queen ||
              p == (straight ? Man.rook : Man.bishop) ||
              (step == 1 && p == Man.king)) {
            return true;
          }
          break;
        }
        fx += dx;
        fy += dy;
      }
    }
    return false;
  }

  int kingOf({required bool white}) =>
      board.indexOf(white ? Man.king : -Man.king);

  bool get inCheck => attacked(kingOf(white: white), byWhite: !white);

  Iterable<ChessMove> _candidates() sync* {
    final sign = white ? 1 : -1;
    for (var from = 0; from < 64; from++) {
      final piece = board[from] * sign;
      if (piece <= 0) continue;
      final x = from % 8;
      final y = from ~/ 8;
      switch (piece) {
        case Man.pawn:
          final ahead = from - 8 * sign;
          Iterable<ChessMove> to(int target) sync* {
            if (target ~/ 8 == 0 || target ~/ 8 == 7) {
              for (final p in const [
                Man.queen,
                Man.knight,
                Man.rook,
                Man.bishop,
              ]) {
                yield ChessMove(from, target, p);
              }
            } else {
              yield ChessMove(from, target);
            }
          }
          if (board[ahead] == 0) {
            yield* to(ahead);
            if (y == (white ? 6 : 1) && board[ahead - 8 * sign] == 0) {
              yield ChessMove(from, ahead - 8 * sign);
            }
          }
          for (final dx in const [-1, 1]) {
            if (x + dx < 0 || x + dx > 7) continue;
            final target = ahead + dx;
            if (board[target] * sign < 0 || target == enPassant) {
              yield* to(target);
            }
          }
        case Man.knight || Man.king:
          for (final (dx, dy) in piece == Man.knight ? _knight : _round) {
            final (tx, ty) = (x + dx, y + dy);
            if (tx < 0 || ty < 0 || tx > 7 || ty > 7) continue;
            if (board[ty * 8 + tx] * sign <= 0) {
              yield ChessMove(from, ty * 8 + tx);
            }
          }
        default:
          final rays = switch (piece) {
            Man.bishop => _diagonal,
            Man.rook => _straight,
            _ => _round,
          };
          for (final (dx, dy) in rays) {
            var (tx, ty) = (x + dx, y + dy);
            while (tx >= 0 && ty >= 0 && tx < 8 && ty < 8) {
              final there = board[ty * 8 + tx] * sign;
              if (there > 0) break;
              yield ChessMove(from, ty * 8 + tx);
              if (there < 0) break;
              tx += dx;
              ty += dy;
            }
          }
      }
    }
  }

  Iterable<ChessMove> get legalMoves => _candidates().where((m) {
    final next = play(m);
    return !next.attacked(next.kingOf(white: white), byWhite: !white);
  });

  bool get isMate => inCheck && legalMoves.isEmpty;

  /// Whether the side to move can force mate in at most [moves] moves.
  bool canMate(int moves) => legalMoves.any((m) => forcesMate(m, moves));

  /// Whether playing [m] keeps a mate in at most [moves] (counting [m]).
  bool forcesMate(ChessMove m, int moves) {
    final next = play(m);
    if (moves <= 1) return next.isMate;
    var any = false;
    for (final reply in next.legalMoves) {
      any = true;
      if (!next.play(reply).canMate(moves - 1)) return false;
    }
    return any || next.inCheck;
  }

  /// Every first move that forces mate in at most [moves].
  List<ChessMove> keys(int moves) => [
    for (final m in legalMoves)
      if (forcesMate(m, moves)) m,
  ];

  /// The defence that leaves the attacker the fewest ways to finish.
  ChessMove? toughestReply() {
    ChessMove? best;
    var fewest = 1 << 30;
    for (final reply in legalMoves) {
      final ways = play(reply).keys(1).length;
      if (ways < fewest) {
        fewest = ways;
        best = reply;
      }
    }
    return best;
  }
}
