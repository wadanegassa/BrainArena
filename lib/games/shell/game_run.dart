import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../../core/game_feel.dart';
import '../../progress/play_record.dart';
import '../game_definition.dart';

/// Game time. Stops while the game is paused or the app is in the background,
/// and takes scheduled callbacks with it, so a pause can never eat a turn.
class GameClock extends ChangeNotifier {
  GameClock([this._offset = Duration.zero]);

  final Duration _offset;
  final Stopwatch _watch = clock.stopwatch();
  final Set<ClockTimer> _timers = {};

  Duration get elapsed => _offset + _watch.elapsed;
  bool get running => _watch.isRunning;

  void start() {
    if (running) return;
    _watch.start();
    for (final t in _timers) {
      t._arm();
    }
    notifyListeners();
  }

  void stop() {
    if (!running) return;
    _watch.stop();
    for (final t in _timers) {
      t._timer?.cancel();
    }
    notifyListeners();
  }

  ClockTimer schedule(Duration delay, VoidCallback callback) {
    final t = ClockTimer._(this, elapsed + delay, callback);
    _timers.add(t);
    if (running) t._arm();
    return t;
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t._timer?.cancel();
    }
    _timers.clear();
    _watch.stop();
    super.dispose();
  }
}

class ClockTimer {
  ClockTimer._(this._clock, this._due, this._callback);

  final GameClock _clock;
  final Duration _due;
  final VoidCallback _callback;
  Timer? _timer;

  void _arm() {
    final left = _due - _clock.elapsed;
    _timer = Timer(left.isNegative ? Duration.zero : left, () {
      _clock._timers.remove(this);
      _callback();
    });
  }

  void cancel() {
    _timer?.cancel();
    _clock._timers.remove(this);
  }
}

/// The contract between the shell and one run of a game.
class GameRun {
  GameRun({
    required this.difficulty,
    required this.seed,
    required this.clock,
    required this.feel,
    required this.finish,
    required this.save,
    required this.pause,
    this.dailyDay,
    this.restored,
  });

  final Difficulty difficulty;
  final int seed;
  final GameClock clock;
  final GameFeel feel;
  final Day? dailyDay;

  /// State passed to [save] earlier, when continuing a game.
  final Map<String, dynamic>? restored;

  /// Ends the run. Only the first call counts.
  final void Function(GameOutcome outcome) finish;
  final void Function(Map<String, dynamic> state) save;
  final VoidCallback pause;
}
