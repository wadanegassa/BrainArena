import 'package:flutter/material.dart';

import 'chess_engine.dart';

/// Pieces drawn as flat shapes on a 100-unit square, so they look the same on
/// every device; chess glyphs in system fonts do not.
Path _outline(int kind) {
  Path polygon(List<(double, double)> points) =>
      Path()..addPolygon([for (final (x, y) in points) Offset(x, y)], true);
  Path circle(double x, double y, double r) =>
      Path()..addOval(Rect.fromCircle(center: Offset(x, y), radius: r));
  Path join(List<Path> parts) =>
      parts.reduce((a, b) => Path.combine(PathOperation.union, a, b));

  final base = Path()
    ..addRRect(RRect.fromLTRBR(24, 77, 76, 90, const Radius.circular(4)));
  return switch (kind) {
    Man.pawn => join([
      base,
      circle(50, 35, 14),
      polygon([(42, 44), (58, 44), (67, 79), (33, 79)]),
    ]),
    Man.knight => join([
      base,
      Path()
        ..moveTo(33, 79)
        ..cubicTo(33, 62, 48, 60, 49, 48)
        ..lineTo(37, 55)
        ..cubicTo(29, 59, 21, 51, 26, 44)
        ..lineTo(38, 25)
        ..lineTo(40, 12)
        ..lineTo(50, 19)
        ..cubicTo(70, 22, 78, 46, 69, 79)
        ..close(),
    ]),
    Man.bishop => join([
      base,
      circle(50, 16, 6),
      Path()..addOval(const Rect.fromLTRB(33, 20, 67, 64)),
      polygon([(41, 56), (59, 56), (67, 79), (33, 79)]),
    ]),
    Man.rook => join([
      base,
      polygon([
        (27, 18), (38, 18), (38, 26), (45, 26), (45, 18), (55, 18), (55, 26), //
        (62, 26), (62, 18), (73, 18), (73, 37), (64, 43), (67, 79), (33, 79),
        (36, 43), (27, 37),
      ]),
    ]),
    Man.queen => join([
      base,
      circle(20, 27, 5.5),
      circle(39, 18, 5.5),
      circle(61, 18, 5.5),
      circle(80, 27, 5.5),
      polygon([
        (20, 28), (35, 50), (39, 19), (50, 47), (61, 19), (65, 50), (80, 28), //
        (69, 79), (31, 79),
      ]),
    ]),
    _ => join([
      base,
      polygon([(46, 8), (54, 8), (54, 34), (46, 34)]),
      polygon([(39, 13), (61, 13), (61, 21), (39, 21)]),
      Path()
        ..moveTo(50, 40)
        ..cubicTo(46, 25, 22, 26, 23, 44)
        ..cubicTo(24, 58, 33, 62, 34, 79)
        ..lineTo(66, 79)
        ..cubicTo(67, 62, 76, 58, 77, 44)
        ..cubicTo(78, 26, 54, 25, 50, 40)
        ..close(),
    ]),
  };
}

final _outlines = [for (var kind = 1; kind <= 6; kind++) _outline(kind)];

class ChessPiece extends StatelessWidget {
  const ChessPiece(this.man, {super.key});

  /// A [Man] code, negative for black.
  final int man;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _PiecePainter(man), child: const SizedBox.expand());
}

class _PiecePainter extends CustomPainter {
  _PiecePainter(this.man);
  final int man;

  static const _ink = Color(0xFF131C0C);
  static const _chalk = Color(0xFFFCFDF8);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.scale(size.width / 100, size.height / 100);
    final shape = _outlines[man.abs() - 1];
    final fill = man > 0 ? _chalk : _ink;
    final edge = man > 0 ? _ink : _chalk;
    canvas
      ..drawPath(
        shape,
        Paint()
          ..color = edge
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeWidth = man > 0 ? 6 : 4,
      )
      ..drawPath(shape, Paint()..color = fill);
    final detail = Paint()
      ..color = edge
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 3.5;
    switch (man.abs()) {
      case Man.bishop:
        canvas.drawLine(const Offset(50, 30), const Offset(58, 42), detail);
      case Man.knight:
        canvas.drawCircle(const Offset(44, 32), 2.8, Paint()..color = edge);
      case Man.rook:
        canvas.drawLine(const Offset(37, 44), const Offset(63, 44), detail);
      case Man.queen || Man.king:
        canvas.drawLine(const Offset(36, 68), const Offset(64, 68), detail);
    }
  }

  @override
  bool shouldRepaint(_PiecePainter old) => old.man != man;
}
