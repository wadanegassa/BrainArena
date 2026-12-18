import 'block_puzzle/block_puzzle.dart';
import 'chess_puzzles/chess_puzzles.dart';
import 'colour_clash/colour_clash.dart';
import 'cross_sums/cross_sums.dart';
import 'dots_boxes/dots_boxes.dart';
import 'echo/echo.dart';
import 'eye_ball/eye_ball.dart';
import 'first_touch/first_touch.dart';
import 'five_letters/five_letters.dart';
import 'four_in_a_row/four_in_a_row.dart';
import 'game_definition.dart';
import 'light_dark/light_dark.dart';
import 'logic_grid/logic_grid.dart';
import 'long_number/long_number.dart';
import 'look_back/look_back.dart';
import 'math_sprint/math_sprint.dart';
import 'memory_match/memory_match.dart';
import 'minesweeper/minesweeper.dart';
import 'number_hunt/number_hunt.dart';
import 'number_merge/number_merge.dart';
import 'odd_one_out/odd_one_out.dart';
import 'pattern_recall/pattern_recall.dart';
import 'picture_cross/picture_cross.dart';
import 'pipeline/pipeline.dart';
import 'reversi/reversi.dart';
import 'ricochet/ricochet.dart';
import 'sequence_master/sequence_master.dart';
import 'slide_puzzle/slide_puzzle.dart';
import 'spot_difference/spot_difference.dart';
import 'sudoku/sudoku.dart';
import 'target_number/target_number.dart';
import 'turned/turned.dart';
import 'vowel_play/vowel_play.dart';
import 'weigh_up/weigh_up.dart';
import 'words/word_rally.dart';
import 'words/word_search.dart';

/// Every game in the app, in circuit order. The daily circuit takes three in
/// a row, wrapping round, so neighbours must come from different categories;
/// a test checks it. The Courts page groups by category instead.
final List<GameDefinition> games = [
  sudoku,
  patternRecall,
  mathSprint,
  ricochet,
  wordSearch,
  spotDifference,
  numberMerge,
  minesweeper,
  memoryMatch,
  sequenceMaster,
  blockPuzzle,
  fiveLetters,
  firstTouch,
  chessPuzzles,
  pictureCross,
  echo,
  crossSums,
  pipeline,
  wordRally,
  numberHunt,
  fourInARow,
  logicGrid,
  longNumber,
  targetNumber,
  slidePuzzle,
  oddOneOut,
  colourClash,
  reversi,
  lightDark,
  lookBack,
  weighUp,
  turnedOrFlipped,
  vowelPlay,
  eyeOnTheBall,
  dotsAndBoxes,
];

GameDefinition? gameById(String? id) {
  for (final g in games) {
    if (g.id == id) return g;
  }
  return null;
}

List<GameDefinition> gamesIn(GameCategory category) => [
  for (final g in games)
    if (g.category == category) g,
];
