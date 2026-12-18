import 'dart:math';
import 'dart:ui';

import 'package:flutter/material.dart';

/// The line markings of a court, laid out for a given size.
class CourtArt {
  const CourtArt({this.lines = const [], this.fills = const [], this.ball});

  final List<Path> lines;
  final List<Path> fills;
  final Offset? ball;
}

/// A game's court: two coats of paint and its own regulation markings.
class CourtStyle {
  const CourtStyle({
    required this.paint,
    required this.surround,
    required this.line,
    required this.art,
  });

  final Color paint;
  final Color surround;

  /// Line paint, and also the colour of text on this court.
  final Color line;

  /// Markings inside a square of side [side].
  final CourtArt Function(double side) art;
}

abstract final class CourtPaints {
  static const white = Color(0xFFFFFFFF);

  static CourtStyle hard(CourtArt Function(double) art) => CourtStyle(
    paint: const Color(0xFF2B5FD0),
    surround: const Color(0xFF1D479F),
    line: white,
    art: art,
  );

  static CourtStyle clay(CourtArt Function(double) art) => CourtStyle(
    paint: const Color(0xFFC24A27),
    surround: const Color(0xFF983618),
    line: white,
    art: art,
  );

  static CourtStyle gym(CourtArt Function(double) art) => CourtStyle(
    paint: const Color(0xFFE3A72F),
    surround: const Color(0xFFC98C17),
    line: const Color(0xFF2A1C04),
    art: art,
  );

  static CourtStyle carpet(CourtArt Function(double) art) => CourtStyle(
    paint: const Color(0xFF7A45A8),
    surround: const Color(0xFF5B2F82),
    line: white,
    art: art,
  );

  static CourtStyle squash(CourtArt Function(double) art) => CourtStyle(
    paint: const Color(0xFFBE2F5F),
    surround: const Color(0xFF921E45),
    line: white,
    art: art,
  );

  static CourtStyle grass(CourtArt Function(double) art) => CourtStyle(
    paint: const Color(0xFF4A7A20),
    surround: const Color(0xFF365C14),
    line: white,
    art: art,
  );

  static CourtStyle track(CourtArt Function(double) art) => CourtStyle(
    paint: const Color(0xFF0F7A6B),
    surround: const Color(0xFF0A5A4F),
    line: white,
    art: art,
  );
}

/// A painted court with [child] on top.
///
/// [drawn] goes from 0 to 1 as the lines are painted on.
class Court extends StatelessWidget {
  const Court({
    super.key,
    required this.style,
    this.drawn = 1,
    this.inset = 10,
    this.centred = false,
    this.child,
  });

  final CourtStyle style;
  final double drawn;
  final double inset;

  /// Markings sit at the right to leave room for words; this puts them in
  /// the middle of a court that has none.
  final bool centred;
  final Widget? child;

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _CourtPainter(style, drawn, inset, centred),
      child: child,
    ),
  );
}

/// A lobby court whose lines are painted as it appears.
class FreshCourt extends StatelessWidget {
  const FreshCourt({
    super.key,
    required this.style,
    required this.duration,
    this.child,
  });

  final CourtStyle style;
  final Duration duration;
  final Widget? child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder(
    tween: Tween(begin: 0.0, end: 1.0),
    duration: duration,
    curve: Curves.easeInOutCubic,
    builder: (_, t, child) =>
        Court(style: style, drawn: t, centred: true, child: child),
    child: child,
  );
}

class _CourtPainter extends CustomPainter {
  _CourtPainter(this.style, this.drawn, this.inset, this.centred);

  final CourtStyle style;
  final double drawn;
  final double inset;
  final bool centred;

  @override
  void paint(Canvas canvas, Size size) {
    final outer = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(6),
    );
    canvas
      ..save()
      ..clipRRect(outer)
      ..drawRect(Offset.zero & size, Paint()..color = style.surround);

    final inner = (Offset.zero & size).deflate(inset);
    canvas
      ..drawRect(inner, Paint()..color = style.paint)
      ..clipRect(inner);

    final stroke = Paint()
      ..color = style.line.withValues(alpha: 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = max(1.5, min(size.shortestSide * 0.011, 3));

    // Markings sit at the right; a wide court leaves room for words.
    final side = inner.height;
    canvas
      ..save()
      ..translate(
        centred
            ? inner.center.dx - min(side, inner.width) / 2
            : inner.right - min(side, inner.width),
        inner.top,
      );
    final scaled = min(side, inner.width);
    final art = style.art(scaled);
    for (final fill in art.fills) {
      canvas.drawPath(
        fill,
        Paint()..color = style.line.withValues(alpha: 0.9 * drawn),
      );
    }
    for (final line in art.lines) {
      _drawPartial(canvas, line, stroke);
    }
    if (art.ball case final ball?) {
      final radius = scaled * 0.045 * Curves.easeOutBack.transform(drawn);
      canvas.drawCircle(ball, radius, Paint()..color = const Color(0xFFFFC62E));
      // Yellow on ochre needs an edge.
      if (style.ballNeedsRim) canvas.drawCircle(ball, radius, stroke);
    }
    canvas.restore();

    _drawPartial(
      canvas,
      Path()..addRect(inner.deflate(stroke.strokeWidth / 2)),
      stroke,
    );
    canvas.restore();
  }

  void _drawPartial(Canvas canvas, Path path, Paint paint) {
    if (drawn >= 1) {
      canvas.drawPath(path, paint);
      return;
    }
    for (final PathMetric m in path.computeMetrics()) {
      canvas.drawPath(m.extractPath(0, m.length * drawn), paint);
    }
  }

  @override
  bool shouldRepaint(_CourtPainter old) =>
      old.style != style ||
      old.drawn != drawn ||
      old.inset != inset ||
      old.centred != centred;
}

extension CourtInk on CourtStyle {
  bool get ballNeedsRim => paint.computeLuminance() > 0.35;

  /// The same paint without markings, for courts that carry figures.
  CourtStyle get bare => CourtStyle(
    paint: paint,
    surround: surround,
    line: line,
    art: (_) => const CourtArt(),
  );

  /// The court's hue, adjusted to be readable on neutral surfaces.
  Color accent(Brightness brightness) => brightness == Brightness.dark
      ? Color.lerp(paint, const Color(0xFFFFFFFF), 0.42)!
      : Color.lerp(paint, const Color(0xFF000000), 0.12)!;
}

/// A patch of plain paint, so markings never run through words.
class CourtPlate extends StatelessWidget {
  const CourtPlate(this.court, {super.key, required this.child});
  final CourtStyle court;
  final Widget child;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: court.paint,
      boxShadow: [
        BoxShadow(color: court.paint, blurRadius: 0, spreadRadius: 6),
      ],
    ),
    child: child,
  );
}
