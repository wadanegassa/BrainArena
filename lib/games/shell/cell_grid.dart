import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../core/court.dart';

/// A court divided into cells, as large as its space allows. One detector
/// covers them all, so a finger can be followed from cell to cell.
class CellGrid extends StatefulWidget {
  const CellGrid({
    super.key,
    required this.court,
    required this.columns,
    required this.rows,
    required this.cell,
    required this.label,
    required this.onTap,
    this.onDrag,
    this.instant = false,
    this.isButton,
    this.padding = 10,
  });

  final CourtStyle court;
  final int columns;
  final int rows;

  /// Builds cell [i], which is [side] wide and high.
  final Widget Function(int i, double side) cell;

  /// What a screen reader says for a cell.
  final String Function(int i) label;
  final ValueChanged<int> onTap;

  /// Called for each new cell a drag reaches; `first` marks where it began.
  final void Function(int cell, {required bool first})? onDrag;

  /// Answers when the finger lands rather than when it lifts.
  final bool instant;
  final bool Function(int i)? isButton;
  final double padding;

  @override
  State<CellGrid> createState() => _CellGridState();
}

class _CellGridState extends State<CellGrid> {
  /// The cell a drag reached last.
  int? _last;
  Offset _finger = Offset.zero;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final side = [
        (box.maxWidth - widget.padding * 2) / widget.columns,
        (box.maxHeight - widget.padding * 2) / widget.rows,
        120.0,
      ].reduce((a, b) => a < b ? a : b);
      int? at(Offset p) {
        final x = (p.dx / side).floor();
        final y = (p.dy / side).floor();
        if (x < 0 || y < 0 || x >= widget.columns || y >= widget.rows) {
          return null;
        }
        return y * widget.columns + x;
      }

      void reach(Offset p, {required bool first}) {
        final i = at(p);
        if (i == null || i == _last) return;
        _last = i;
        widget.onDrag!(i, first: first);
      }

      // A quick finger jumps over cells, so walk the way it came.
      void follow(Offset to) {
        final way = to - _finger;
        final steps = (way.distance / (side / 3)).ceil();
        for (var i = 1; i <= steps; i++) {
          reach(_finger + way * (i / steps), first: false);
        }
        _finger = to;
      }

      void tap(Offset p) {
        final i = at(p);
        if (i != null) widget.onTap(i);
      }

      return Center(
        child: Container(
          padding: EdgeInsets.all(widget.padding),
          decoration: BoxDecoration(
            color: widget.court.surround,
            borderRadius: BorderRadius.circular(6),
          ),
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            dragStartBehavior: DragStartBehavior.down,
            onTapDown: widget.instant ? (d) => tap(d.localPosition) : null,
            onTapUp: widget.instant ? null : (d) => tap(d.localPosition),
            onPanStart: widget.onDrag == null
                ? null
                : (d) {
                    _last = null;
                    _finger = d.localPosition;
                    reach(_finger, first: true);
                  },
            onPanUpdate: widget.onDrag == null
                ? null
                : (d) => follow(d.localPosition),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var y = 0; y < widget.rows; y++)
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      for (var x = 0; x < widget.columns; x++)
                        _cell(y * widget.columns + x, side),
                    ],
                  ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _cell(int i, double side) {
    final button = widget.isButton?.call(i) ?? true;
    return Semantics(
      key: ValueKey('cell-$i'),
      // Cells that are not buttons would otherwise be read out as one.
      container: true,
      button: button,
      label: widget.label(i),
      excludeSemantics: true,
      onTap: button ? () => widget.onTap(i) : null,
      child: SizedBox.square(dimension: side, child: widget.cell(i, side)),
    );
  }
}

/// "Row 2, column 3", counted from the top left.
String placeOf(int cell, int columns) =>
    'Row ${cell ~/ columns + 1}, column ${cell % columns + 1}';

/// A disc on a board: yellow is always the player.
class Disc extends StatelessWidget {
  const Disc(this.size, {super.key, required this.mine, this.marked = false});

  final double size;
  final bool mine;

  /// Ringed, for the last move or a winning line.
  final bool marked;

  static const _yellow = Color(0xFFFFC62E);
  static const _dark = Color(0xFF13201F);

  @override
  Widget build(BuildContext context) => Center(
    child: AnimatedContainer(
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : const Duration(milliseconds: 260),
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: mine ? _yellow : _dark,
      ),
      child: marked
          ? Container(
              width: size * 0.5,
              height: size * 0.5,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: mine ? _dark : Colors.white,
                  width: 2.5,
                ),
              ),
            )
          : null,
    ),
  );
}
