import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../progress/play_record.dart';
import '../../progress/progress.dart';
import '../names.dart';

/// Games per day over twelve weeks. Tap a day to read it.
class ActivityChart extends StatefulWidget {
  const ActivityChart(this.progress, {super.key});
  final Progress progress;

  @override
  State<ActivityChart> createState() => _ActivityChartState();
}

class _ActivityChartState extends State<ActivityChart> {
  static const _weeks = 12;
  static const _gap = 3.0;
  Day? _picked;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final p = widget.progress;
    final today = p.today;
    final first = today.plus(1 - today.weekday - (_weeks - 1) * 7);

    // One hue, deeper for more: 1, 2-3, 4 or more.
    Color shade(int n) => switch (n) {
      0 => c.raised,
      1 => Color.lerp(c.raised, c.good, 0.4)!,
      < 4 => Color.lerp(c.raised, c.good, 0.7)!,
      _ => c.good,
    };

    final played = [
      for (var i = 0; i < _weeks * 7; i++)
        if (p.activity.containsKey(first.plus(i))) first.plus(i),
    ];
    final total = played.fold(0, (sum, d) => sum + p.activity[d]!);
    final picked = _picked;

    return Semantics(
      label:
          '${plural(total, 'game')} on ${plural(played.length, 'day')} '
          'in the last twelve weeks',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final side = (box.maxWidth + _gap) / _weeks - _gap;
              // Wide, short cells keep the chart compact on big screens.
              final height = side.clamp(0.0, 26.0);
              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTapDown: (d) {
                  final week = d.localPosition.dx ~/ (side + _gap);
                  final row = d.localPosition.dy ~/ (height + _gap);
                  final day = first.plus(
                    week.clamp(0, _weeks - 1) * 7 + row.clamp(0, 6),
                  );
                  setState(
                    () => _picked = day == _picked || day.daysUntil(today) < 0
                        ? null
                        : day,
                  );
                },
                child: Row(
                  children: [
                    for (var w = 0; w < _weeks; w++)
                      Padding(
                        padding: EdgeInsets.only(
                          right: w == _weeks - 1 ? 0 : _gap,
                        ),
                        child: Column(
                          children: [
                            for (var d = 0; d < 7; d++)
                              Builder(
                                builder: (context) {
                                  final day = first.plus(w * 7 + d);
                                  final future = day.daysUntil(today) < 0;
                                  return Container(
                                    width: side,
                                    height: height,
                                    margin: EdgeInsets.only(
                                      bottom: d == 6 ? 0 : _gap,
                                    ),
                                    decoration: BoxDecoration(
                                      color: future
                                          ? null
                                          : shade(p.activity[day] ?? 0),
                                      borderRadius: BorderRadius.circular(3),
                                      border: day == picked
                                          ? Border.all(color: c.ink, width: 2)
                                          : null,
                                    ),
                                  );
                                },
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 10),
          Text(
            picked == null
                ? '${plural(total, 'game')} on ${plural(played.length, 'day')}. '
                      'Tap a day to see it.'
                : '${dayLabel(picked, today)}: '
                      '${plural(p.activity[picked] ?? 0, 'game')}',
            style: ArenaType.small.copyWith(color: c.muted),
          ),
        ],
      ),
    );
  }
}
