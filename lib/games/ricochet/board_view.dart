import 'dart:math';

import 'package:flutter/material.dart';

import '../../core/court.dart';
import 'ricochet_engine.dart';

/// The Ricochet court. Also used, for real, in onboarding.
class RicochetBoardView extends StatelessWidget {
  const RicochetBoardView({
    super.key,
    required this.board,
    required this.court,
    required this.onGate,
    this.flight = 0,
    this.picked,
    this.mirrorsVisible = true,
    this.revealed = false,
  });

  final RicochetBoard board;
  final CourtStyle court;

  /// Null while taps are not accepted.
  final ValueChanged<Gate>? onGate;

  /// 0 at the entry gate, 1 at the exit.
  final double flight;
  final Gate? picked;
  final bool mirrorsVisible;

  /// Whether the true exit may be shown.
  final bool revealed;

  static String gateName(Gate g) => switch (g.side) {
    Heading.up => 'Top gate ${g.index + 1}',
    Heading.down => 'Bottom gate ${g.index + 1}',
    Heading.left => 'Left gate ${g.index + 1}',
    Heading.right => 'Right gate ${g.index + 1}',
  };

  String get _description {
    final entry = 'Ball enters at ${gateName(board.entry)}.';
    if (!mirrorsVisible) return '$entry Mirrors are hidden.';
    final mirrors = [
      for (final MapEntry(key: c, value: m) in board.mirrors.entries)
        'row ${c.y + 1} column ${c.x + 1} '
            '${m == Mirror.rising ? 'rising to the right' : 'falling to the right'}',
    ]..sort();
    return '$entry Mirrors: ${mirrors.join('; ')}.';
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: LayoutBuilder(
      builder: (context, box) {
        final unit = box.maxWidth / (board.size + 2);
        return Stack(
          children: [
            Positioned.fill(
              child: Semantics(
                label: _description,
                child: CustomPaint(
                  painter: _BoardPainter(
                    board: board,
                    court: court,
                    flight: flight,
                    picked: picked,
                    mirrors: mirrorsVisible,
                    revealed: revealed,
                    open: onGate != null,
                  ),
                ),
              ),
            ),
            if (onGate != null)
              for (final gate in board.gates)
                if (gate != board.entry)
                  Positioned(
                    left: _gateCell(gate, board.size).dx * unit,
                    top: _gateCell(gate, board.size).dy * unit,
                    width: unit,
                    height: unit,
                    child: Semantics(
                      button: true,
                      label: gateName(gate),
                      onTap: () => onGate!(gate),
                      child: GestureDetector(
                        key: ValueKey(gate),
                        behavior: HitTestBehavior.opaque,
                        excludeFromSemantics: true,
                        onTap: () => onGate!(gate),
                      ),
                    ),
                  ),
          ],
        );
      },
    ),
  );
}

/// Position of a gate in the ring around the board, in cells.
Offset _gateCell(Gate g, int size) => switch (g.side) {
  Heading.up => Offset(g.index + 1, 0),
  Heading.down => Offset(g.index + 1, size + 1),
  Heading.left => Offset(0, g.index + 1),
  Heading.right => Offset(size + 1, g.index + 1),
};

class _BoardPainter extends CustomPainter {
  _BoardPainter({
    required this.board,
    required this.court,
    required this.flight,
    required this.picked,
    required this.mirrors,
    required this.revealed,
    required this.open,
  });

  final RicochetBoard board;
  final CourtStyle court;
  final double flight;
  final Gate? picked;
  final bool mirrors;
  final bool revealed;
  final bool open;

  static const _yellow = Color(0xFFFFC62E);

  @override
  void paint(Canvas canvas, Size size) {
    final n = board.size;
    final unit = size.width / (n + 2);
    Offset centre(Offset cell) => (cell + const Offset(0.5, 0.5)) * unit;

    canvas.drawRRect(
      RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(6)),
      Paint()..color = court.surround,
    );
    final inner = Rect.fromLTWH(unit, unit, n * unit, n * unit);
    canvas.drawRect(inner, Paint()..color = court.paint);

    final faint = Paint()
      ..color = court.line.withValues(alpha: 0.2)
      ..strokeWidth = 1;
    for (var i = 1; i < n; i++) {
      final at = unit * (i + 1);
      canvas
        ..drawLine(Offset(at, inner.top), Offset(at, inner.bottom), faint)
        ..drawLine(Offset(inner.left, at), Offset(inner.right, at), faint);
    }
    canvas.drawRect(
      inner,
      Paint()
        ..color = court.line
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    for (final gate in board.gates) {
      final at = centre(_gateCell(gate, n));
      if (gate == board.entry) continue;
      final chosen = gate == picked;
      final isExit = revealed && gate == board.shot.exit;
      canvas.drawCircle(
        at,
        unit * (chosen || isExit ? 0.34 : 0.17),
        Paint()
          ..color = court.line.withValues(
            alpha: open || chosen || isExit ? 1 : 0.45,
          )
          ..style = chosen ? PaintingStyle.fill : PaintingStyle.stroke
          ..strokeWidth = isExit ? 4 : 2.5,
      );
    }

    if (mirrors) {
      final bar = Paint()
        ..color = court.line
        ..strokeCap = StrokeCap.round
        ..strokeWidth = max(4, unit * 0.13);
      for (final MapEntry(key: cell, value: mirror) in board.mirrors.entries) {
        final c = centre(Offset(cell.x + 1, cell.y + 1));
        final h = unit * 0.31;
        final rising = mirror == Mirror.rising;
        canvas.drawLine(
          c + Offset(-h, rising ? h : -h),
          c + Offset(h, rising ? -h : h),
          bar,
        );
      }
    }

    final points = [
      centre(_gateCell(board.entry, n)),
      for (final c in board.shot.path) centre(Offset(c.x + 1, c.y + 1)),
      centre(_gateCell(board.shot.exit, n)),
    ];
    final travelled = flight * (points.length - 1);
    final leg = min(travelled.floor(), points.length - 2);
    final ball = Offset.lerp(points[leg], points[leg + 1], travelled - leg)!;
    if (flight > 0) {
      final trail = Path()..moveTo(points.first.dx, points.first.dy);
      for (var i = 1; i <= leg; i++) {
        trail.lineTo(points[i].dx, points[i].dy);
      }
      trail.lineTo(ball.dx, ball.dy);
      canvas.drawPath(
        trail,
        Paint()
          ..color = _yellow
          ..style = PaintingStyle.stroke
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round
          ..strokeWidth = unit * 0.1,
      );
    } else {
      // Which way it will go.
      final heading = board.entry.side.opposite;
      final along = Offset(heading.dx.toDouble(), heading.dy.toDouble());
      final across = Offset(-along.dy, along.dx);
      final tip = ball + along * unit * 0.62;
      canvas.drawPath(
        Path()
          ..moveTo(tip.dx, tip.dy)
          ..lineTo(
            (tip - along * unit * 0.2 + across * unit * 0.17).dx,
            (tip - along * unit * 0.2 + across * unit * 0.17).dy,
          )
          ..lineTo(
            (tip - along * unit * 0.2 - across * unit * 0.17).dx,
            (tip - along * unit * 0.2 - across * unit * 0.17).dy,
          )
          ..close(),
        Paint()..color = _yellow,
      );
    }
    canvas.drawCircle(ball, unit * 0.27, Paint()..color = _yellow);
  }

  @override
  bool shouldRepaint(_BoardPainter old) =>
      old.board != board ||
      old.flight != flight ||
      old.picked != picked ||
      old.mirrors != mirrors ||
      old.revealed != revealed ||
      old.open != open ||
      old.court != court;
}
