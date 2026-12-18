import 'dart:math';

import '../game_definition.dart';

/// Something the open numbers prove.
class MineProof {
  const MineProof({
    required this.safe,
    required this.mines,
    required this.because,
    required this.text,
  });

  final Set<int> safe;
  final Set<int> mines;

  /// The open numbers the proof rests on.
  final Set<int> because;
  final String text;
}

class MineField {
  MineField(this.columns, this.rows, this.mines, this.start);

  final int columns;
  final int rows;
  final Set<int> mines;

  /// Opened for the player, so nobody has to begin with a blind guess.
  final int start;

  int get size => columns * rows;

  late final List<List<int>> around = [
    for (var i = 0; i < size; i++)
      [
        for (var dy = -1; dy <= 1; dy++)
          for (var dx = -1; dx <= 1; dx++)
            if ((dx != 0 || dy != 0) &&
                i % columns + dx >= 0 &&
                i % columns + dx < columns &&
                i ~/ columns + dy >= 0 &&
                i ~/ columns + dy < rows)
              i + dy * columns + dx,
      ],
  ];

  late final List<int> counts = [
    for (var i = 0; i < size; i++) around[i].where(mines.contains).length,
  ];

  static (int columns, int rows, int mines) shape(Difficulty d) => switch (d) {
    Difficulty.easy => (8, 10, 10),
    Difficulty.medium => (9, 12, 18),
    Difficulty.hard => (9, 15, 27),
    Difficulty.master => (9, 16, 32),
  };

  /// Deals fields until one can be cleared by reasoning alone.
  factory MineField.generate(Difficulty difficulty, int seed) {
    final random = Random(seed);
    var (columns, rows, count) = shape(difficulty);
    for (var attempt = 1; ; attempt++) {
      // Thin out rather than search for ever.
      if (attempt % 400 == 0) count--;
      final x = 1 + random.nextInt(columns - 2);
      final y = 1 + random.nextInt(rows - 2);
      final start = y * columns + x;
      final cells = [
        for (var i = 0; i < columns * rows; i++)
          if ((i % columns - x).abs() > 1 || (i ~/ columns - y).abs() > 1) i,
      ]..shuffle(random);
      final field = MineField(columns, rows, cells.take(count).toSet(), start);
      if (field.isSolvable) return field;
    }
  }

  /// [start]'s whole empty region, by flood fill.
  Set<int> openFrom(int cell, Set<int> alreadyOpen) {
    final out = <int>{};
    final queue = [cell];
    while (queue.isNotEmpty) {
      final at = queue.removeLast();
      if (alreadyOpen.contains(at) || mines.contains(at) || !out.add(at)) {
        continue;
      }
      if (counts[at] == 0) queue.addAll(around[at]);
    }
    return out;
  }

  bool get isSolvable {
    final open = openFrom(start, const {});
    final known = <int>{};
    while (open.length < size - mines.length) {
      final proof = prove(open, known);
      if (proof == null) return false;
      known.addAll(proof.mines);
      for (final cell in proof.safe) {
        open.addAll(openFrom(cell, open));
      }
    }
    return true;
  }

  /// The next thing that follows from what is open and the [known] mines.
  MineProof? prove(Set<int> open, Set<int> known) {
    final facts = <(int, Set<int>, int)>[];
    for (final cell in open) {
      if (counts[cell] == 0) continue;
      final hidden = <int>{};
      var left = counts[cell];
      for (final n in around[cell]) {
        if (known.contains(n)) {
          left--;
        } else if (!open.contains(n)) {
          hidden.add(n);
        }
      }
      if (hidden.isEmpty) continue;
      if (left == 0) {
        return MineProof(
          safe: hidden,
          mines: const {},
          because: {cell},
          text:
              'This ${counts[cell]} already has all its mines, so the other '
              'squares around it are safe.',
        );
      }
      if (left == hidden.length) {
        return MineProof(
          safe: const {},
          mines: hidden,
          because: {cell},
          text: left == counts[cell]
              ? 'This ${counts[cell]} touches exactly ${counts[cell]} covered '
                    '${left == 1 ? 'square, so it is a mine' : 'squares, so they are all mines'}.'
              : 'This ${counts[cell]} still needs $left more, and only $left '
                    'covered ${left == 1 ? 'square is' : 'squares are'} left.',
        );
      }
      facts.add((cell, hidden, left));
    }
    for (final (a, small, few) in facts) {
      for (final (b, large, many) in facts) {
        if (a == b || small.length >= large.length) continue;
        if (!large.containsAll(small)) continue;
        final rest = large.difference(small);
        if (many == few) {
          return MineProof(
            safe: rest,
            mines: const {},
            because: {a, b},
            text:
                'The ${counts[a]} keeps its mines in squares the '
                '${counts[b]} also touches. That covers the ${counts[b]}, so '
                'its other squares are safe.',
          );
        }
        if (many - few == rest.length) {
          return MineProof(
            safe: const {},
            mines: rest,
            because: {a, b},
            text:
                'Compare the ${counts[a]} and the ${counts[b]}. Their shared '
                "squares can't hold enough mines, so the rest must.",
          );
        }
      }
    }
    final hidden = {
      for (var i = 0; i < size; i++)
        if (!open.contains(i) && !known.contains(i)) i,
    };
    final left = mines.length - known.length;
    if (hidden.isNotEmpty && left == 0) {
      return MineProof(
        safe: hidden,
        mines: const {},
        because: const {},
        text: 'Every mine is accounted for. Whatever is left is safe.',
      );
    }
    return null;
  }
}

enum Dig { ignored, opened, mine, cleared }

class MinesGame {
  MinesGame(this.field) {
    open.addAll(field.openFrom(field.start, open));
  }

  MinesGame.fromJson(Map<String, dynamic> json)
    : field = MineField(
        json['columns'] as int,
        json['rows'] as int,
        (json['mines'] as List).cast<int>().toSet(),
        json['start'] as int,
      ) {
    open.addAll((json['open'] as List).cast<int>());
    flags.addAll((json['flags'] as List).cast<int>());
    hit.addAll((json['hit'] as List).cast<int>());
    hints = json['hints'] as int;
  }

  static const lives = 3;

  final MineField field;
  final Set<int> open = {};
  final Set<int> flags = {};

  /// Mines stepped on. They stay visible and count as found.
  final Set<int> hit = {};
  int hints = 0;

  bool get cleared => open.length == field.size - field.mines.length;
  bool get lost => hit.length >= lives;
  int get minesLeft => field.mines.length - flags.length - hit.length;

  Dig dig(int cell) {
    if (cleared || lost || flags.contains(cell) || hit.contains(cell)) {
      return Dig.ignored;
    }
    if (open.contains(cell)) return _digAround(cell);
    if (field.mines.contains(cell)) {
      hit.add(cell);
      return Dig.mine;
    }
    open.addAll(field.openFrom(cell, open));
    flags.removeAll(open);
    return cleared ? Dig.cleared : Dig.opened;
  }

  /// Tapping a number whose mines are all marked opens the rest around it.
  Dig _digAround(int cell) {
    final near = field.around[cell];
    final marked = near.where((n) => flags.contains(n) || hit.contains(n));
    final rest = [
      for (final n in near)
        if (!open.contains(n) && !flags.contains(n) && !hit.contains(n)) n,
    ];
    if (rest.isEmpty || marked.length != field.counts[cell]) {
      return Dig.ignored;
    }
    var result = Dig.opened;
    for (final n in rest) {
      if (open.contains(n)) continue;
      final r = dig(n);
      if (r == Dig.mine) result = Dig.mine;
    }
    return result == Dig.mine
        ? Dig.mine
        : cleared
        ? Dig.cleared
        : Dig.opened;
  }

  bool toggleFlag(int cell) {
    if (open.contains(cell) || hit.contains(cell)) return false;
    if (!flags.remove(cell)) flags.add(cell);
    return true;
  }

  /// The next useful proof. Flags are only the player's opinion, so nothing
  /// is derived from them, but mines they already marked are not repeated.
  MineProof? hint() {
    final known = {...hit};
    while (true) {
      final proof = field.prove(open, known);
      if (proof == null) return null;
      final wrong = proof.safe.intersection(flags);
      if (wrong.isNotEmpty) {
        return MineProof(
          safe: wrong,
          mines: const {},
          because: proof.because,
          text: "There's a flag on a safe square. ${proof.text}",
        );
      }
      if (proof.safe.isNotEmpty || !flags.containsAll(proof.mines)) {
        return proof;
      }
      known.addAll(proof.mines);
    }
  }

  void take(MineProof proof) {
    flags
      ..removeAll(proof.safe)
      ..addAll(proof.mines);
    for (final cell in proof.safe) {
      open.addAll(field.openFrom(cell, open));
    }
    flags.removeAll(open);
  }

  double performance(Duration time, Difficulty d) {
    if (!cleared) {
      return 0.4 * open.length / (field.size - field.mines.length);
    }
    final par = const [120, 300, 540, 720][d.index];
    final over = (time.inSeconds / par - 1).clamp(0.0, 2.0);
    return (1 - 0.15 * hit.length - 0.08 * hints - 0.2 * over).clamp(0.2, 1.0);
  }

  Map<String, dynamic> toJson() => {
    'columns': field.columns,
    'rows': field.rows,
    'mines': field.mines.toList(),
    'start': field.start,
    'open': open.toList(),
    'flags': flags.toList(),
    'hit': hit.toList(),
    'hints': hints,
  };
}
