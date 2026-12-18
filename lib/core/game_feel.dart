import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

enum Sfx { tap, bounce, right, wrong, win, level }

/// Sound and touch together, so every game answers the hand the same way.
class GameFeel {
  GameFeel();

  bool sound = true;
  bool haptics = true;

  final Map<Sfx, Future<AudioPool?>> _pools = {};

  void tap() => _play(Sfx.tap, HapticFeedback.selectionClick);
  void bounce() => _play(Sfx.bounce, HapticFeedback.lightImpact);
  void right() => _play(Sfx.right, HapticFeedback.lightImpact);
  void wrong() => _play(Sfx.wrong, HapticFeedback.heavyImpact);
  void win() => _play(Sfx.win, HapticFeedback.mediumImpact);
  void level() => _play(Sfx.level, HapticFeedback.mediumImpact);

  void _play(Sfx sfx, Future<void> Function() haptic) {
    if (haptics) haptic().ignore();
    if (sound) _start(sfx).ignore();
  }

  // A device that cannot play a sound must still be able to play the game, so
  // audio failures are logged and dropped.
  Future<void> _start(Sfx sfx) async {
    try {
      final pool = await (_pools[sfx] ??= _load(sfx));
      await pool?.start(volume: 0.7);
    } on Object catch (e) {
      debugPrint('Sound ${sfx.name} failed: $e');
    }
  }

  Future<AudioPool?> _load(Sfx sfx) async {
    try {
      return await AudioPool.create(
        source: AssetSource('audio/${sfx.name}.wav'),
        maxPlayers: 3,
        playerMode: PlayerMode.lowLatency,
        // Never interrupt the player's own music, and obey the silent switch.
        audioContext: AudioContextConfig(
          focus: AudioContextConfigFocus.mixWithOthers,
          respectSilence: true,
        ).build(),
      );
    } on Object catch (e) {
      debugPrint('Sound ${sfx.name} unavailable: $e');
      return null;
    }
  }

  Future<void> dispose() async {
    for (final pool in _pools.values) {
      await (await pool)?.dispose();
    }
  }
}

/// For tests and previews.
class SilentFeel extends GameFeel {
  SilentFeel() {
    sound = false;
    haptics = false;
  }
}
