# BrainArena

Thirty-five brain games in one offline-first Flutter app. Every game is a court:
it has its own paint, its own line markings, and the same yellow ball.

| Skill | Games |
| --- | --- |
| Logic | Sudoku, Minesweeper, Picture Cross, Logic Grid, Light and Dark |
| Memory | Pattern Recall, Memory Match, Echo, Long Number, Look Back |
| Numbers | Math Sprint, Sequence Master, Cross Sums, Make the Number, Weigh It Up |
| Space | Ricochet, Block Puzzle, Pipeline, Slide Puzzle, Turned or Flipped |
| Words | Word Search, Five Letters, Word Rally, Odd One Out, Vowel Play |
| Focus | Spot the Difference, First Touch, Number Hunt, Colour Clash, Eye on the Ball |
| Strategy | Number Merge, Chess Puzzles, Four in a Row, Reversi, Dots and Boxes |

A daily circuit of three games, XP and levels, a streak that forgives one
missed day a week, achievements, skill ratings and full history all work with
no network and no account.

## Running

    flutter pub get
    flutter run
    tool/test.sh                    # the whole suite, in parallel
    SHOTS=/tmp/shots tool/test.sh   # also writes a PNG of every screen

After changing a table in `lib/data/database.dart`, raise `schemaVersion`, add
a migration and run `dart run build_runner build`.

## How it fits together

- `lib/games/<game>/`: one folder per game. The engine is plain Dart with no
  Flutter imports; the screen draws it.
- `lib/games/shell/`: lobby, pause, clock, saving and results, shared by all,
  plus common parts such as the touch grid and the keypad.
- `lib/progress/`: XP, levels, streaks, achievements and the circuit, all
  derived from the list of finished games.
- `lib/data/`: Drift database, settings and Riverpod providers.
- `lib/features/`: Today, Courts, You, history, settings and onboarding.

Play records are only ever added and have globally unique ids, so sync could
later be done by merging two devices' lists.

## Adding a game

1. Write an engine and a screen that takes a `GameRun`. Draw all randomness
   from `run.seed`, schedule through `run.clock` so that pausing works, and
   call `run.finish` once.
2. Describe it with a `GameDefinition` and add it to `lib/games/registry.dart`.
   Keep neighbours in that list from different skills; a test checks it.

Never change a released game's `id`: saved records refer to it.

## Puzzle data

- `tool/mine_chess.dart` finds the chess puzzles by self-play and keeps only
  those proven to have one solution. The tests prove them again.
- `tool/make_sounds.py` synthesises the sound effects.

## Releasing on Android

Create a keystore, then `android/key.properties`:

    storeFile=/path/to/upload.jks
    storePassword=...
    keyAlias=upload
    keyPassword=...

Without it, release builds are signed with the debug key.
