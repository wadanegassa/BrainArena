import 'package:flutter/widgets.dart';

import '../core/court.dart';
import 'shell/game_run.dart';

enum Difficulty {
  easy('Easy'),
  medium('Medium'),
  hard('Hard'),
  master('Master');

  const Difficulty(this.label);
  final String label;
}

/// The seven skills. Each has its own court paint, so colour alone tells a
/// returning player what kind of game they are looking at.
enum GameCategory {
  logic('Logic'),
  memory('Memory'),
  numbers('Numbers'),
  space('Space'),
  words('Words'),
  focus('Focus'),
  strategy('Strategy');

  const GameCategory(this.label);
  final String label;
}

/// What a game reports when it ends.
class GameOutcome {
  const GameOutcome({
    required this.won,
    required this.score,
    required this.performance,
    required this.headline,
    this.facts = const [],
    this.metrics = const {},
  });

  final bool won;
  final int score;

  /// 0..1 relative to this difficulty. Drives XP, balls and rating.
  final double performance;
  final String headline;

  /// Two or three label/value pairs for the result screen.
  final List<(String, String)> facts;

  /// Numbers kept for achievements and statistics.
  final Map<String, int> metrics;
}

/// Everything the app needs to know about a game.
///
/// To add a game: write one of these and list it in `registry.dart`. The
/// lobby, pause, results, XP, records, saving and the daily circuit all come
/// from the shell.
class GameDefinition {
  const GameDefinition({
    required this.id,
    required this.name,
    required this.category,
    required this.skill,
    required this.tagline,
    required this.rules,
    required this.difficultyNotes,
    required this.court,
    required this.build,
    this.resumable = false,
  });

  /// Stored in the database; never change it once released.
  final String id;
  final String name;
  final GameCategory category;

  /// What it trains, in a word or two. Shown on the court.
  final String skill;
  final String tagline;
  final List<String> rules;
  final Map<Difficulty, String> difficultyNotes;
  final CourtStyle court;

  /// Whether the game calls [GameRun.save] and can be continued later.
  final bool resumable;
  final Widget Function(GameRun run) build;
}
