import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import 'game_run.dart';

/// The frame every game plays in: pause, a scoreboard, a board and controls.
/// Upright it stacks; on a wide screen the controls move beside the board.
class GameScaffold extends StatelessWidget {
  const GameScaffold({
    super.key,
    required this.run,
    required this.scoreboard,
    required this.board,
    this.prompt,
    this.controls,
  });

  final GameRun run;
  final List<Widget> scoreboard;
  final Widget? prompt;
  final Widget board;
  final Widget? controls;

  @override
  Widget build(BuildContext context) {
    final bar = Row(
      children: [
        RoundIconButton(
          Icons.pause_rounded,
          label: 'Pause',
          onTap: run.pause,
          background: context.arena.raised,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final s in scoreboard)
                Flexible(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 24),
                    child: s,
                  ),
                ),
            ],
          ),
        ),
      ],
    );

    return MediaQuery.withClampedTextScaling(
      // Boards are sized to the screen; beyond this the figures stop fitting.
      maxScaleFactor: 1.3,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, box) {
            final wide = box.maxWidth > box.maxHeight * 1.1;
            if (wide) {
              return Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Expanded(flex: 5, child: Center(child: board)),
                    const SizedBox(width: 24),
                    Expanded(
                      flex: 4,
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Column(
                            children: [
                              bar,
                              Expanded(
                                child: Center(
                                  child: SingleChildScrollView(
                                    child: Column(
                                      children: [
                                        ?prompt,
                                        if (prompt != null && controls != null)
                                          const SizedBox(height: 16),
                                        ?controls,
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }
            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    children: [
                      bar,
                      const SizedBox(height: 12),
                      ?prompt,
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Center(child: board),
                        ),
                      ),
                      ?controls,
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

/// A control beside the board: an icon over a word.
class GameTool extends StatelessWidget {
  const GameTool(
    this.icon,
    this.text, {
    super.key,
    required this.onTap,
    this.on = false,
  });

  final IconData icon;
  final String text;
  final VoidCallback? onTap;

  /// Filled in, for a mode that stays active.
  final bool on;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    return Expanded(
      child: Pressable(
        onTap: onTap,
        selected: on ? true : null,
        child: Container(
          height: 60,
          margin: const EdgeInsets.symmetric(horizontal: 3),
          decoration: BoxDecoration(
            color: on ? c.ink : null,
            borderRadius: BorderRadius.circular(30),
          ),
          child: Opacity(
            opacity: onTap == null ? 0.4 : 1,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: on ? c.ground : c.ink),
                const SizedBox(height: 2),
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      text,
                      maxLines: 1,
                      style: ArenaType.small.copyWith(
                        color: on ? c.ground : c.ink,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// One of a few answers. Turns green or red, with a mark, once judged.
class AnswerButton extends StatelessWidget {
  const AnswerButton(
    this.text, {
    super.key,
    required this.onTap,
    this.verdict,
    this.leading,
  });

  final String text;
  final VoidCallback? onTap;
  final bool? verdict;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final judged = verdict != null;
    return Padding(
      padding: const EdgeInsets.all(4),
      child: Pressable(
        label: switch (verdict) {
          null => text,
          true => '$text, right',
          false => '$text, wrong',
        },
        onTap: onTap,
        child: AnimatedContainer(
          duration: context.motion(160),
          height: 68,
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          decoration: ShapeDecoration(
            color: switch (verdict) {
              null => c.surface,
              true => c.good,
              false => c.danger,
            },
            shape: const StadiumBorder(),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (judged)
                  Icon(
                    verdict! ? Icons.check_rounded : Icons.close_rounded,
                    color: c.surface,
                  )
                else
                  ?leading,
                Text(
                  text,
                  style: ArenaType.digit(
                    28,
                  ).copyWith(color: judged ? c.surface : c.ink),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// A short line above or below a board that changes as the game does.
class GameNote extends StatelessWidget {
  const GameNote(this.text, {super.key, this.color});
  final String text;
  final Color? color;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Text(
      text,
      textAlign: TextAlign.center,
      style: ArenaType.prompt.copyWith(color: color),
    ),
  );
}

/// Stands in for a board that is still being generated.
class SettingBoard extends StatelessWidget {
  const SettingBoard({super.key});

  @override
  Widget build(BuildContext context) => Text(
    'Setting the board',
    style: ArenaType.body.copyWith(color: context.arena.muted),
  );
}

/// A hint explains itself, then offers to make the move.
class HintPanel extends StatelessWidget {
  const HintPanel({
    super.key,
    required this.text,
    required this.action,
    required this.onTake,
    required this.onDismiss,
  });

  final String text;
  final String action;
  final VoidCallback onTake;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(
        liveRegion: true,
        child: Text(text, textAlign: TextAlign.center, style: ArenaType.body),
      ),
      const SizedBox(height: 12),
      Row(
        children: [
          Expanded(
            child: ArenaButton("I'll do it", quiet: true, onTap: onDismiss),
          ),
          const SizedBox(width: 10),
          Expanded(child: ArenaButton(action, onTap: onTake)),
        ],
      ),
    ],
  );
}

/// Plays [child] with a short sideways shake whenever [count] goes up.
class Shake extends StatefulWidget {
  const Shake({super.key, required this.count, required this.child});

  final int count;
  final Widget child;

  @override
  State<Shake> createState() => _ShakeState();
}

class _ShakeState extends State<Shake> with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 320),
  );

  @override
  void didUpdateWidget(Shake old) {
    super.didUpdateWidget(old);
    if (widget.count > old.count && !context.calm) _controller.forward(from: 0);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (_, child) => Transform.translate(
      offset: Offset(
        sin(_controller.value * pi * 5) * 10 * (1 - _controller.value),
        0,
      ),
      child: child,
    ),
    child: widget.child,
  );
}

/// One figure on the scoreboard.
class Figure extends StatelessWidget {
  const Figure(this.label, this.value, {super.key});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => FigureFrame(
    label,
    child: Text(value, maxLines: 1, style: ArenaType.score(26)),
  );
}

class FigureFrame extends StatelessWidget {
  const FigureFrame(this.label, {super.key, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => MergeSemantics(
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            label,
            maxLines: 1,
            style: ArenaType.small.copyWith(color: context.arena.muted),
          ),
        ),
        FittedBox(fit: BoxFit.scaleDown, child: child),
      ],
    ),
  );
}

/// Misses still allowed, shown as balls.
class Lives extends StatelessWidget {
  const Lives({super.key, required this.left, this.of = 3});

  final int left;
  final int of;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    return FigureFrame(
      'Lives',
      child: Semantics(
        label: '$left',
        child: SizedBox(
          height: 26,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < of; i++)
                AnimatedContainer(
                  duration: context.motion(250),
                  width: 14,
                  height: 14,
                  margin: EdgeInsets.only(left: i == 0 ? 0 : 5),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < left ? c.ink : Colors.transparent,
                    border: Border.all(
                      color: i < left ? c.ink : c.muted,
                      width: 1.5,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A running clock. Ticks four times a second, and only while time does.
class ClockFigure extends StatefulWidget {
  const ClockFigure(this.label, this.clock, {super.key, this.countdown});

  final String label;
  final GameClock clock;

  /// Counts down from this instead of up from zero.
  final Duration? countdown;

  @override
  State<ClockFigure> createState() => _ClockFigureState();
}

class _ClockFigureState extends State<ClockFigure> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    widget.clock.addListener(_sync);
    _sync();
  }

  void _sync() {
    _timer?.cancel();
    _timer = widget.clock.running
        ? Timer.periodic(
            const Duration(milliseconds: 250),
            (_) => setState(() {}),
          )
        : null;
  }

  @override
  void dispose() {
    _timer?.cancel();
    widget.clock.removeListener(_sync);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final elapsed = widget.clock.elapsed;
    var shown = elapsed;
    if (widget.countdown case final total?) {
      // Round up, so the last second reads 1 and not 0.
      final left = total - elapsed;
      shown = Duration(seconds: (left.inMilliseconds / 1000).ceil());
      if (shown.isNegative) shown = Duration.zero;
    }
    return Figure(widget.label, formatClock(shown));
  }
}

/// A line that runs out. Follows the game clock, so it freezes on pause.
class TimeLine extends StatefulWidget {
  const TimeLine({
    super.key,
    required this.clock,
    required this.from,
    required this.length,
    required this.color,
    this.active = true,
  });

  final GameClock clock;
  final Duration from;
  final Duration length;
  final Color color;

  /// When false the line stays where it stopped.
  final bool active;

  @override
  State<TimeLine> createState() => _TimeLineState();
}

class _TimeLineState extends State<TimeLine>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker((_) => _measure());
  final ValueNotifier<double> _left = ValueNotifier(1);

  @override
  void initState() {
    super.initState();
    widget.clock.addListener(_sync);
    _measure();
    _sync();
  }

  @override
  void didUpdateWidget(TimeLine old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _measure() {
    final used = widget.clock.elapsed - widget.from;
    _left.value = (1 - used.inMicroseconds / widget.length.inMicroseconds)
        .clamp(0.0, 1.0);
  }

  void _sync() {
    final run = widget.active && widget.clock.running;
    if (run && !_ticker.isActive) _ticker.start();
    if (!run && _ticker.isActive) _ticker.stop();
  }

  @override
  void dispose() {
    widget.clock.removeListener(_sync);
    _ticker.dispose();
    _left.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
    child: SizedBox(
      height: 6,
      width: double.infinity,
      child: CustomPaint(
        painter: _TimeLinePainter(_left, widget.color, context.arena.raised),
      ),
    ),
  );
}

class _TimeLinePainter extends CustomPainter {
  _TimeLinePainter(this.left, this.color, this.track) : super(repaint: left);

  final ValueNotifier<double> left;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    const r = Radius.circular(3);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(Offset.zero & size, r),
        Paint()..color = track,
      )
      ..drawRRect(
        RRect.fromRectAndRadius(
          Offset.zero & Size(size.width * left.value, size.height),
          r,
        ),
        Paint()..color = color,
      );
  }

  @override
  bool shouldRepaint(_TimeLinePainter old) =>
      old.color != color || old.track != track;
}
