import 'dart:math';

import '../game_definition.dart';
import 'word_lists.dart';

/// A straight run of cells.
typedef Run = List<int>;

class WordSearch {
  WordSearch._(this.side, this.theme, this.letters, this.words, this.places);

  final int side;
  final String theme;

  /// One letter per cell.
  final String letters;
  final List<String> words;

  /// Where each word lies, first letter first.
  final List<Run> places;

  static const _directions = [
    (1, 0), (0, 1), (1, 1), (1, -1), //
    (-1, 0), (0, -1), (-1, -1), (-1, 1),
  ];

  factory WordSearch.generate(Difficulty difficulty, int seed) {
    final random = Random(seed);
    final (side, count, ways) = const [
      (8, 6, 2),
      (9, 8, 4),
      (10, 10, 8),
      (11, 11, 8),
    ][difficulty.index];
    final theme = wordThemes[random.nextInt(wordThemes.length)];
    while (true) {
      final pool = theme.words.where((w) => w.length <= side).toList()
        ..shuffle(random);
      final words = pool.take(count).toList()
        // Long words first, while there is room.
        ..sort((a, b) => b.length.compareTo(a.length));
      final grid = List<String?>.filled(side * side, null);
      final places = <Run>[];
      for (final word in words) {
        final run = _place(grid, side, word, ways, random);
        if (run == null) break;
        places.add(run);
      }
      if (places.length < words.length) continue;
      // Fill from the words' own letters, so the filler doesn't stand out.
      final filler = words.join();
      final letters = [
        for (final cell in grid) cell ?? filler[random.nextInt(filler.length)],
      ].join();
      final search = WordSearch._(side, theme.name, letters, words, places);
      if (words.every((w) => search._occurrences(w) == 1)) return search;
    }
  }

  static Run? _place(
    List<String?> grid,
    int side,
    String word,
    int ways,
    Random random,
  ) {
    for (var attempt = 0; attempt < 200; attempt++) {
      final (dx, dy) = _directions[random.nextInt(ways)];
      final run = _run(
        side,
        random.nextInt(side),
        random.nextInt(side),
        dx,
        dy,
        word.length,
      );
      if (run == null) continue;
      var fits = true;
      for (final (i, cell) in run.indexed) {
        if (grid[cell] != null && grid[cell] != word[i]) fits = false;
      }
      if (!fits) continue;
      for (final (i, cell) in run.indexed) {
        grid[cell] = word[i];
      }
      return run;
    }
    return null;
  }

  static Run? _run(int side, int x, int y, int dx, int dy, int length) {
    final endX = x + dx * (length - 1);
    final endY = y + dy * (length - 1);
    if (endX < 0 || endY < 0 || endX >= side || endY >= side) return null;
    return [for (var i = 0; i < length; i++) (y + dy * i) * side + x + dx * i];
  }

  int _occurrences(String word) {
    var n = 0;
    for (var cell = 0; cell < letters.length; cell++) {
      if (letters[cell] != word[0]) continue;
      for (final (dx, dy) in _directions) {
        final run = _run(side, cell % side, cell ~/ side, dx, dy, word.length);
        if (run != null && read(run) == word) n++;
      }
    }
    return n;
  }

  String read(Run run) => [for (final c in run) letters[c]].join();

  /// The straight run from [from] that ends nearest to [to].
  Run between(int from, int to) {
    final (x, y) = (from % side, from ~/ side);
    final (dx, dy) = (to % side - x, to ~/ side - y);
    if (dx == 0 && dy == 0) return [from];
    final eighth = (atan2(dy, dx) / (pi / 4)).round() % 8;
    final (sx, sy) = const [
      (1, 0), (1, 1), (0, 1), (-1, 1), //
      (-1, 0), (-1, -1), (0, -1), (1, -1),
    ][eighth];
    var length = max(dx.abs(), dy.abs()) + 1;
    while (true) {
      final run = _run(side, x, y, sx, sy, length);
      if (run != null) return run;
      length--;
    }
  }

  /// Index of the word lying on [run], read either way; -1 if none.
  int match(Run run) {
    final word = read(run);
    final back = word.split('').reversed.join();
    return words.indexWhere((w) => w == word || w == back);
  }
}
