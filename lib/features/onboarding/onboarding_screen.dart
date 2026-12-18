import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import '../../data/settings.dart';
import '../../games/ricochet/board_view.dart';
import '../../games/ricochet/ricochet.dart';
import '../../games/ricochet/ricochet_engine.dart';
import '../../games/registry.dart';
import '../settings/settings_screen.dart';

/// No slides about features: the first screen is a game.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final _board = RicochetBoard(
    size: 4,
    entry: (side: Heading.left, index: 2),
    mirrors: const {
      (x: 2, y: 2): Mirror.rising,
      (x: 2, y: 0): Mirror.falling,
      (x: 0, y: 1): Mirror.falling,
      (x: 3, y: 3): Mirror.rising,
      (x: 1, y: 3): Mirror.falling,
    },
  );
  late final _flight =
      AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 1000),
      )..addStatusListener((s) {
        if (s != AnimationStatus.completed) return;
        setState(() => _landed = true);
        final feel = ref.read(gameFeelProvider);
        _right ? feel.right() : feel.wrong();
      });

  Gate? _picked;
  bool _landed = false;
  bool _naming = false;

  bool get _right => _picked == _board.shot.exit;

  @override
  void dispose() {
    _flight.dispose();
    super.dispose();
  }

  void _call(Gate gate) {
    ref.read(gameFeelProvider).tap();
    setState(() => _picked = gate);
    if (context.calm) _flight.duration = const Duration(milliseconds: 1);
    _flight.forward(from: 0);
  }

  void _again() => setState(() {
    _picked = null;
    _landed = false;
    _flight.value = 0;
  });

  void _enter() {
    ref.read(settingsProvider.notifier).finishOnboarding();
    context.go('/');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: AnimatedSwitcher(
            duration: context.motion(260),
            child: _naming ? _name(context) : _firstShot(context),
          ),
        ),
      ),
    ),
  );

  Widget _firstShot(BuildContext context) {
    final c = context.arena;
    return CustomScrollView(
      key: const ValueKey('shot'),
      slivers: [
        SliverFillRemaining(
          hasScrollBody: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'BrainArena',
                  style: ArenaType.heading.copyWith(color: c.muted),
                ),
                const SizedBox(height: 12),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    !_landed
                        ? 'Where does the ball come out?'
                        : _right
                        ? 'You read that well'
                        : 'It came out on the left',
                    style: ArenaType.display.copyWith(fontSize: 32),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  !_landed
                      ? 'It turns at every mirror. Tap a circle on the edge.'
                      : _right
                      ? 'That was Ricochet, one of ${games.length} games to play.'
                      : 'Trace it once more, or come in and warm up.',
                  style: ArenaType.body.copyWith(color: c.muted),
                ),
                const SizedBox(height: 22),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 420),
                  child: AnimatedBuilder(
                    animation: _flight,
                    builder: (_, _) => RicochetBoardView(
                      board: _board,
                      court: ricochet.court,
                      flight: _flight.value,
                      picked: _picked,
                      revealed: _landed,
                      onGate: _picked == null ? _call : null,
                    ),
                  ),
                ),
                const Spacer(),
                const SizedBox(height: 20),
                if (_landed) ...[
                  ArenaButton(
                    'Enter the arena',
                    onTap: () => setState(() => _naming = true),
                  ),
                  const SizedBox(height: 10),
                ],
                if (_landed && !_right)
                  ArenaButton('Try again', quiet: true, onTap: _again)
                else if (!_landed)
                  ArenaButton(
                    'Skip',
                    quiet: true,
                    onTap: () => setState(() => _naming = true),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _name(BuildContext context) {
    final c = context.arena;
    return ListView(
      key: const ValueKey('name'),
      padding: const EdgeInsets.fromLTRB(24, 64, 24, 24),
      children: [
        Text('What should we call you?', style: ArenaType.display),
        const SizedBox(height: 10),
        Text(
          'It only appears on your own page, and you can change it later.',
          style: ArenaType.body.copyWith(color: c.muted),
        ),
        const SizedBox(height: 26),
        NameField(
          initial: ref.read(settingsProvider).name,
          onChanged: ref.read(settingsProvider.notifier).setName,
        ),
        const SizedBox(height: 26),
        ArenaButton("See today's circuit", onTap: _enter),
      ],
    );
  }
}
