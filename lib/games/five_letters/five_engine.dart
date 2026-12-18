import 'dart:math';

import '../game_definition.dart';

/// Answers only. Any five letters are accepted as a guess, so no player is
/// told that a word they know does not exist.
const fiveLetterWords =
    'APPLE BEACH BRAIN BREAD BRICK BRIDE BRUSH CABIN CANDY CHAIR CHALK CHESS '
    'CHEST CLIMB CLOCK CLOUD COACH COAST CORAL COUNT CROWN DAILY DANCE DREAM '
    'DRESS DRINK DRIVE EARTH EIGHT ELBOW EMPTY ENJOY EVENT EXTRA FAITH FENCE '
    'FIELD FLAME FLOOR FLUTE FOCUS FRAME FRESH FRONT FRUIT GHOST GIANT GLASS '
    'GLOBE GLOVE GRAIN GRAPE GRASS GREEN GROUP GUARD GUEST GUIDE HAPPY HEART '
    'HONEY HORSE HOTEL HOUSE HUMAN IMAGE JEWEL JUDGE JUICE KNIFE KNOCK LABEL '
    'LARGE LAUGH LEMON LEVEL LIGHT LIMIT LUCKY LUNCH MAGIC MAPLE MARCH MATCH '
    'MEDAL METAL MODEL MONEY MONTH MOUSE MOUTH MUSIC NIGHT NOISE NORTH NURSE '
    'OCEAN OLIVE ONION ORBIT ORDER PAINT PANEL PAPER PARTY PEACE PEARL PHONE '
    'PIANO PILOT PLACE PLANE PLANT PLATE POINT POUND POWER PRIZE PROUD QUEEN '
    'QUICK QUIET RADIO RANCH RIVER ROBOT ROUND ROYAL SCALE SCARF SCORE SHAPE '
    'SHARE SHARP SHEEP SHELL SHIRT SHORE SKILL SLEEP SMILE SMOKE SNAKE SOLID '
    'SOUND SOUTH SPACE SPARK SPICE SPOON SPORT STAGE STAIR STAMP STEAM STONE '
    'STORM STORY STUDY SUGAR SWEET TABLE TEACH THANK THUMB TIGER TITLE TOAST '
    'TOOTH TOUCH TOWER TRACK TRADE TRAIN TREAT TRUCK TRUST TULIP UNCLE UNDER '
    'VALUE VIDEO VISIT VOICE WASTE WATCH WATER WHEEL WHITE WORLD WRIST WRITE '
    'YOUNG ZEBRA';

enum Letter { absent, present, right }

class FiveGame {
  FiveGame(this.difficulty, int seed) {
    final all = fiveLetterWords.split(' ');
    answer = all[Random(seed).nextInt(all.length)];
  }

  FiveGame.restore(this.difficulty, int seed, Map<String, dynamic> json) {
    final all = fiveLetterWords.split(' ');
    answer = all[Random(seed).nextInt(all.length)];
    guesses.addAll((json['guesses'] as List).cast<String>());
  }

  final Difficulty difficulty;
  late final String answer;
  final List<String> guesses = [];

  int get limit => const [7, 6, 6, 5][difficulty.index];

  /// From Hard up, what has been revealed must be used.
  bool get strict => difficulty.index >= Difficulty.hard.index;
  String? get clue =>
      difficulty == Difficulty.easy ? 'It starts with ${answer[0]}' : null;
  bool get won => guesses.lastOrNull == answer;
  bool get isOver => won || guesses.length >= limit;

  double get performance => won ? 1 - 0.6 * (guesses.length - 1) / limit : 0;

  /// Repeated letters are marked only as often as they occur.
  List<Letter> judge(String guess) {
    final out = List.filled(5, Letter.absent);
    final spare = <String, int>{};
    for (var i = 0; i < 5; i++) {
      if (guess[i] == answer[i]) {
        out[i] = Letter.right;
      } else {
        spare.update(answer[i], (n) => n + 1, ifAbsent: () => 1);
      }
    }
    for (var i = 0; i < 5; i++) {
      final left = spare[guess[i]] ?? 0;
      if (out[i] != Letter.right && left > 0) {
        out[i] = Letter.present;
        spare[guess[i]] = left - 1;
      }
    }
    return out;
  }

  /// The best that is known about each tried letter.
  Map<String, Letter> get known {
    final out = <String, Letter>{};
    for (final g in guesses) {
      for (final (i, l) in judge(g).indexed) {
        final old = out[g[i]];
        if (old == null || l.index > old.index) out[g[i]] = l;
      }
    }
    return out;
  }

  /// Why a guess is not allowed, or null.
  String? objection(String guess) {
    if (guess.length < 5) return 'Five letters, please';
    if (guesses.contains(guess)) return 'You have tried that one';
    if (!strict) return null;
    for (final g in guesses) {
      for (final (i, l) in judge(g).indexed) {
        if (l == Letter.right && guess[i] != g[i]) {
          return '${g[i]} belongs in place ${i + 1}';
        }
        if (l == Letter.present && !guess.contains(g[i])) {
          return 'Use the ${g[i]} you found';
        }
      }
    }
    return null;
  }

  Map<String, dynamic> toJson() => {'guesses': guesses};
}
