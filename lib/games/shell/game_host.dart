import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/progress_repository.dart';
import '../../data/providers.dart';
import '../../progress/daily.dart';
import '../../progress/play_record.dart';
import '../game_definition.dart';
import 'game_run.dart';
import 'lobby.dart';
import 'results.dart';

/// Takes one game from lobby to result. Owns everything a run needs that is
/// not the game itself: time, pausing, saving and recording.
class GameHost extends ConsumerStatefulWidget {
  const GameHost({super.key, required this.game, this.day, this.heroTag});

  final GameDefinition game;

  /// Set when playing a circuit game.
  final Day? day;
  final String? heroTag;

  static String path(GameDefinition game, {Day? day, String? from}) => Uri(
    path: '/play/${game.id}',
    queryParameters: {'day': ?day?.iso, 'from': ?from},
  ).toString().replaceFirst(RegExp(r'\?$'), '');

  @override
  ConsumerState<GameHost> createState() => _GameHostState();
}

class _GameHostState extends ConsumerState<GameHost> {
  GameRun? _run;
  GameOutcome? _outcome;
  RecordedRun? _recorded;
  Object? _recordError;
  Map<String, dynamic>? _lastState;
  bool _paused = false;
  late final AppLifecycleListener _lifecycle;

  // Read once: providers must not be touched while disposing.
  late final ProgressRepository _repository = ref.read(repositoryProvider);

  @override
  void initState() {
    super.initState();
    _repository;
    _lifecycle = AppLifecycleListener(onInactive: _pause, onHide: _pause);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _run?.clock.dispose();
    super.dispose();
  }

  bool get _playing => _run != null && _outcome == null;

  void _start(Difficulty difficulty, {SavedRun? saved}) {
    _run?.clock.dispose();
    final seed =
        saved?.seed ??
        switch (widget.day) {
          final day? => DailyCircuit.seedFor(day, widget.game.id),
          null => Random().nextInt(1 << 31),
        };
    late final GameRun run;
    run = GameRun(
      difficulty: difficulty,
      seed: seed,
      dailyDay: widget.day,
      restored: saved?.state,
      clock: GameClock(saved?.elapsed ?? Duration.zero)..start(),
      feel: ref.read(gameFeelProvider),
      pause: _pause,
      save: (state) {
        if (_run != run || !_playing) return;
        _lastState = state;
        _save();
      },
      finish: (outcome) {
        if (_run == run && _playing) _finish(outcome);
      },
    );
    setState(() {
      _run = run;
      _outcome = null;
      _recorded = null;
      _recordError = null;
      _lastState = saved?.state;
      _paused = false;
    });
  }

  void _save() {
    final run = _run;
    final state = _lastState;
    if (run == null || state == null) return;
    _repository
        .save(
          SavedRun(
            gameId: widget.game.id,
            difficulty: run.difficulty,
            seed: run.seed,
            elapsed: run.clock.elapsed,
            state: state,
            dailyDay: run.dailyDay,
          ),
        )
        .catchError((Object e) => debugPrint('Saving failed: $e'));
  }

  void _pause() {
    if (!_playing || _paused) return;
    _run!.clock.stop();
    _save();
    setState(() => _paused = true);
  }

  void _resume() {
    setState(() => _paused = false);
    _run!.clock.start();
  }

  void _finish(GameOutcome outcome) {
    _run!.clock.stop();
    setState(() => _outcome = outcome);
    _record();
  }

  Future<void> _record() async {
    final run = _run!;
    setState(() => _recordError = null);
    try {
      final recorded = await _repository.record(
        gameId: widget.game.id,
        difficulty: run.difficulty,
        outcome: _outcome!,
        duration: run.clock.elapsed,
        dailyDay: run.dailyDay,
      );
      if (!mounted || _run != run) return;
      setState(() => _recorded = recorded);
      if (recorded.leveledUp || recorded.unlocked.isNotEmpty) {
        run.feel.level();
      } else if (recorded.record.won) {
        run.feel.win();
      }
    } on Object catch (e) {
      debugPrint('Recording failed: $e');
      if (mounted && _run == run) setState(() => _recordError = e);
    }
  }

  void _leave() => context.canPop() ? context.pop() : context.go('/');

  @override
  Widget build(BuildContext context) {
    final Widget page;
    if (_outcome case final outcome?) {
      page = ResultView(
        key: const ValueKey('result'),
        game: widget.game,
        difficulty: _run!.difficulty,
        outcome: outcome,
        recorded: _recorded,
        failed: _recordError != null,
        onRetrySave: _record,
        onReplay: () => _start(_run!.difficulty),
        onLeave: _leave,
      );
    } else if (_run case final run?) {
      page = Stack(
        key: ObjectKey(run),
        children: [
          // Hidden, not just covered: a pause must not be a free look.
          Offstage(
            offstage: _paused,
            child: TickerMode(enabled: !_paused, child: widget.game.build(run)),
          ),
          if (_paused)
            _PauseView(
              game: widget.game,
              onResume: _resume,
              onRestart: widget.day == null || !widget.game.resumable
                  ? () => _start(run.difficulty)
                  : null,
              onLeave: _leave,
            ),
        ],
      );
    } else {
      page = Lobby(
        key: const ValueKey('lobby'),
        game: widget.game,
        day: widget.day,
        heroTag: widget.heroTag,
        onPlay: _start,
        onLeave: _leave,
      );
    }

    return PopScope(
      canPop: !_playing,
      onPopInvokedWithResult: (popped, _) {
        if (popped) return;
        _paused ? _resume() : _pause();
      },
      child: Scaffold(
        body: AnimatedSwitcher(
          duration: context.motion(260),
          child: SizedBox.expand(key: page.key, child: page),
        ),
      ),
    );
  }
}

class _PauseView extends StatelessWidget {
  const _PauseView({
    required this.game,
    required this.onResume,
    required this.onRestart,
    required this.onLeave,
  });

  final GameDefinition game;
  final VoidCallback onResume;
  final VoidCallback? onRestart;
  final VoidCallback onLeave;

  @override
  Widget build(BuildContext context) {
    final court = game.court;
    final icons = court.line.computeLuminance() > 0.5
        ? Brightness.light
        : Brightness.dark;
    return AnnotatedRegion(
      // The court fills the screen, so the system's icons follow its ink.
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: icons,
        statusBarBrightness: icons == Brightness.light
            ? Brightness.dark
            : Brightness.light,
        systemNavigationBarColor: court.surround,
        systemNavigationBarContrastEnforced: false,
        systemNavigationBarIconBrightness: icons,
      ),
      child: ColoredBox(
        color: court.surround,
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(28),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Time out',
                      style: ArenaType.display.copyWith(color: court.line),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      game.resumable
                          ? 'Your board is saved. Come back to it whenever you like.'
                          : 'The clock has stopped. If you leave now, this game '
                                "won't count.",
                      style: ArenaType.body.copyWith(color: court.line),
                    ),
                    const SizedBox(height: 32),
                    ArenaButton(
                      'Resume',
                      fill: court.line,
                      ink: court.surround,
                      onTap: onResume,
                    ),
                    const SizedBox(height: 12),
                    if (onRestart != null) ...[
                      ArenaButton(
                        'Start over',
                        quiet: true,
                        ink: court.line,
                        onTap: onRestart,
                      ),
                      const SizedBox(height: 12),
                    ],
                    ArenaButton(
                      'Leave',
                      quiet: true,
                      ink: court.line,
                      onTap: onLeave,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
