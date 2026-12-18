import 'package:flutter/material.dart';

import 'theme.dart';

/// The app's one touch response: a small, quick press.
class Pressable extends StatefulWidget {
  const Pressable({
    super.key,
    required this.onTap,
    required this.child,
    this.label,
    this.selected,
    this.scale = 0.97,
  });

  final VoidCallback? onTap;
  final Widget child;

  /// Replaces the child's own text for screen readers.
  final String? label;
  final bool? selected;
  final double scale;

  @override
  State<Pressable> createState() => _PressableState();
}

class _PressableState extends State<Pressable> {
  bool _down = false;
  bool _focused = false;

  void _set(bool down) {
    if (_down != down && mounted) setState(() => _down = down);
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    return Semantics(
      button: true,
      enabled: enabled,
      selected: widget.selected,
      label: widget.label,
      excludeSemantics: widget.label != null,
      onTap: widget.label != null ? widget.onTap : null,
      child: FocusableActionDetector(
        enabled: enabled,
        mouseCursor: enabled
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onShowFocusHighlight: (f) => setState(() => _focused = f),
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onTap?.call();
              return null;
            },
          ),
        },
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: widget.onTap,
          onTapDown: enabled ? (_) => _set(true) : null,
          onTapUp: enabled ? (_) => _set(false) : null,
          onTapCancel: enabled ? () => _set(false) : null,
          child: AnimatedScale(
            scale: _down && !context.calm ? widget.scale : 1,
            duration: const Duration(milliseconds: 90),
            curve: Curves.easeOut,
            child: DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: _focused
                    ? Border.all(color: context.arena.ink, width: 2)
                    : null,
              ),
              child: widget.child,
            ),
          ),
        ),
      ),
    );
  }
}

/// Courts are square-cornered; things you press are round, like balls.
class ArenaButton extends StatelessWidget {
  const ArenaButton(
    this.text, {
    super.key,
    required this.onTap,
    this.fill,
    this.ink,
    this.quiet = false,
  });

  final String text;
  final VoidCallback? onTap;
  final Color? fill;
  final Color? ink;

  /// Outline only, for the secondary choice.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final background = fill ?? c.ink;
    final foreground = ink ?? (quiet ? c.ink : c.ground);
    return Opacity(
      opacity: onTap == null ? 0.45 : 1,
      child: Pressable(
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 54),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
          decoration: ShapeDecoration(
            color: quiet ? null : background,
            shape: StadiumBorder(
              side: quiet
                  ? BorderSide(
                      color: foreground.withValues(alpha: 0.45),
                      width: 1.5,
                    )
                  : BorderSide.none,
            ),
          ),
          child: Text(
            text,
            textAlign: TextAlign.center,
            style: ArenaType.button.copyWith(color: foreground),
          ),
        ),
      ),
    );
  }
}

class RoundIconButton extends StatelessWidget {
  const RoundIconButton(
    this.icon, {
    super.key,
    required this.label,
    required this.onTap,
    this.color,
    this.background,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final Color? color;
  final Color? background;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    label: label,
    child: SizedBox.square(
      dimension: 48,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: background ?? Colors.transparent,
        ),
        child: Icon(icon, size: 24, color: color ?? context.arena.ink),
      ),
    ),
  );
}

/// Pick one of a few. Used for difficulty and theme.
class Segments<T> extends StatelessWidget {
  const Segments({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.locked = const {},
  });

  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;

  /// Still tappable, so the caller can explain how to unlock it.
  final Set<T> locked;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: ShapeDecoration(
        color: c.raised,
        shape: const StadiumBorder(),
      ),
      child: Row(
        children: [
          for (final MapEntry(key: option, value: text) in options.entries)
            Expanded(
              child: Pressable(
                label: locked.contains(option) ? '$text, locked' : text,
                selected: option == value,
                onTap: () => onChanged(option),
                child: AnimatedContainer(
                  duration: context.motion(160),
                  constraints: const BoxConstraints(minHeight: 44),
                  alignment: Alignment.center,
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: ShapeDecoration(
                    color: option == value ? c.ink : c.raised,
                    shape: const StadiumBorder(),
                  ),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (locked.contains(option))
                          Padding(
                            padding: const EdgeInsets.only(right: 4),
                            child: Icon(
                              Icons.lock_rounded,
                              size: 13,
                              color: option == value ? c.ground : c.muted,
                            ),
                          ),
                        Text(
                          text,
                          style: ArenaType.small.copyWith(
                            fontWeight: FontWeight.w600,
                            color: option == value
                                ? c.ground
                                : locked.contains(option)
                                ? c.muted
                                : c.ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Three balls: the rating for a run.
class Balls extends StatelessWidget {
  const Balls(
    this.count, {
    super.key,
    this.size = 14,
    required this.empty,
    this.rim = false,
  });

  final int count;
  final double size;
  final Color empty;

  /// Outlines earned balls too, for paint close to the ball's own yellow.
  final bool rim;

  @override
  Widget build(BuildContext context) => Semantics(
    label: '$count of 3 balls',
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < 3; i++)
          Padding(
            padding: EdgeInsets.only(right: i < 2 ? size * 0.35 : 0),
            child: TweenAnimationBuilder(
              tween: Tween(begin: i < count ? 0.0 : 1.0, end: 1.0),
              duration: context.motion(350 + i * 180),
              curve: Interval(
                i * 0.25,
                1,
                curve: i < count ? Curves.easeOutBack : Curves.linear,
              ),
              builder: (_, t, _) => Transform.scale(
                scale: t,
                child: Container(
                  width: size,
                  height: size,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: i < count ? context.arena.ball : null,
                    border: i < count && !rim
                        ? null
                        : Border.all(color: empty, width: 1.5),
                  ),
                ),
              ),
            ),
          ),
      ],
    ),
  );
}

/// Keeps reading width sensible on tablets and desktops.
class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.children,
    this.bottom = 32,
    this.maxWidth = 600,
  });

  final List<Widget> children;
  final double bottom;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: ListView(
          padding: EdgeInsets.fromLTRB(20, 16, 20, bottom),
          children: children,
        ),
      ),
    ),
  );
}

/// Room for two columns side by side.
bool isWide(BuildContext context) => MediaQuery.sizeOf(context).width >= 840;

/// [main] and [side] next to each other on a wide screen, stacked otherwise.
class TwoColumns extends StatelessWidget {
  const TwoColumns({super.key, required this.main, required this.side});

  final List<Widget> main;
  final List<Widget> side;

  @override
  Widget build(BuildContext context) {
    Widget column(List<Widget> children) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    );
    if (!isWide(context)) return column([...main, ...side]);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(flex: 6, child: column(main)),
        const SizedBox(width: 40),
        Expanded(flex: 5, child: column(side)),
      ],
    );
  }
}

/// Lets a list dissolve above the buttons below it instead of being cut off
/// in the middle of a line.
class SoftEnd extends StatelessWidget {
  const SoftEnd({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ground = context.arena.ground;
    return Stack(
      children: [
        child,
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          height: 28,
          child: IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [ground.withValues(alpha: 0), ground],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

String formatClock(Duration d) {
  final s = d.inSeconds;
  final mm = (s ~/ 60) % 60;
  final ss = (s % 60).toString().padLeft(2, '0');
  return s >= 3600
      ? '${s ~/ 3600}:${mm.toString().padLeft(2, '0')}:$ss'
      : '$mm:$ss';
}

/// 12345 → 12,345
String formatNumber(int n) =>
    n.toString().replaceAllMapped(RegExp(r'(?<=\d)(?=(\d{3})+$)'), (_) => ',');

String plural(int n, String one, [String? many]) =>
    '$n ${n == 1 ? one : many ?? '${one}s'}';
