import 'dart:math';

import '../game_definition.dart';

/// Wording for one set of things to be matched.
class Facet {
  const Facet(this.title, this.items, this.who, this.does, this.doesNot);

  final String title;
  final List<String> items;

  /// Patterns with `@` for the item: "the @ player", "plays @",
  /// "doesn't play @".
  final String who;
  final String does;
  final String doesNot;
}

class GridTheme {
  const GridTheme(
    this.intro,
    this.a,
    this.order,
    this.before,
    this.rightBefore,
  );

  final String intro;
  final Facet a;

  /// Items run from first to last.
  final Facet order;
  final String before;
  final String rightBefore;
}

const _names = [
  'Ada', 'Ben', 'Cleo', 'Dev', 'Ezra', 'Finn', 'Gita', 'Hugo', 'Iris', //
  'Juno', 'Kofi', 'Lena',
];

const gridThemes = [
  GridTheme(
    'Who plays what, and who finished where?',
    Facet(
      'Sport',
      ['Golf', 'Judo', 'Tennis', 'Squash', 'Rowing', 'Boxing', 'Hockey'],
      'the @ player',
      'does @',
      "doesn't do @",
    ),
    Facet(
      'Place',
      ['1st', '2nd', '3rd', '4th', '5th'],
      'whoever came @',
      'came @',
      "didn't come @",
    ),
    'finished ahead of',
    'finished one place ahead of',
  ),
  GridTheme(
    'Who ordered what, and at which table?',
    Facet(
      'Drink',
      ['Tea', 'Cocoa', 'Juice', 'Coffee', 'Water', 'Cola', 'Milk'],
      'the @ drinker',
      'ordered @',
      "didn't order @",
    ),
    Facet(
      'Table',
      ['1', '2', '3', '4', '5'],
      'the guest at table @',
      'sat at table @',
      "didn't sit at table @",
    ),
    'has a lower table number than',
    'has the table number just before',
  ),
  GridTheme(
    'Who flies where, and at what time?',
    Facet(
      'City',
      ['Rome', 'Oslo', 'Lima', 'Cairo', 'Delhi', 'Paris', 'Tokyo'],
      'the @ traveller',
      'is going to @',
      "isn't going to @",
    ),
    Facet(
      'Time',
      ['8:00', '9:00', '10:00', '11:00', '12:00'],
      'whoever leaves at @',
      'leaves at @',
      "doesn't leave at @",
    ),
    'leaves earlier than',
    'leaves one hour before',
  ),
  GridTheme(
    'Which kit, and which lane?',
    Facet(
      'Kit',
      ['Red', 'Blue', 'Green', 'White', 'Black', 'Gold', 'Pink'],
      'the runner in @',
      'wears @',
      "doesn't wear @",
    ),
    Facet(
      'Lane',
      ['1', '2', '3', '4', '5'],
      'the runner in lane @',
      'runs in lane @',
      "doesn't run in lane @",
    ),
    'has a lower lane number than',
    'has the lane number just before',
  ),
];

/// A thing in the puzzle. [facet] 0 is the people, 1 the theme's own set,
/// 2 the ordered set.
typedef Thing = ({int facet, int item});

/// For each person, their item in facets 1 and 2.
class Matching {
  const Matching(this.a, this.order);
  final List<int> a;
  final List<int> order;

  int personOf(Thing t) => switch (t.facet) {
    0 => t.item,
    1 => a.indexOf(t.item),
    _ => order.indexOf(t.item),
  };

  bool same(Thing x, Thing y) => personOf(x) == personOf(y);
  int rank(Thing t) => order[personOf(t)];
}

class Clue {
  const Clue(this.text, this.holds, this.weight);
  final String text;
  final bool Function(Matching m) holds;

  /// How directly it gives the answer away; generous levels draw heavy ones.
  final int weight;
}

class LogicPuzzle {
  LogicPuzzle._({
    required this.size,
    required this.intro,
    required this.facets,
    required this.solution,
    required this.clues,
  });

  final int size;
  final String intro;

  /// Titles and labels for people, theme set and ordered set.
  final List<(String, List<String>)> facets;
  final Matching solution;
  final List<Clue> clues;

  static final Map<int, List<List<int>>> _orders = {};

  static List<List<int>> _permutations(int n) => _orders[n] ??= () {
    List<List<int>> build(List<int> rest) => rest.isEmpty
        ? [[]]
        : [
            for (final x in rest)
              for (final tail in build([...rest]..remove(x))) [x, ...tail],
          ];
    return build(List.generate(n, (i) => i));
  }();

  static List<Matching> everyMatching(int n) => [
    for (final a in _permutations(n))
      for (final b in _permutations(n)) Matching(a, b),
  ];

  factory LogicPuzzle.generate(Difficulty difficulty, int seed) {
    final random = Random(seed);
    final size = const [3, 4, 4, 5][difficulty.index];
    final theme = gridThemes[random.nextInt(gridThemes.length)];
    final names = (List.of(_names)..shuffle(random)).take(size).toList()
      ..sort();
    final items = (List.of(theme.a.items)..shuffle(random)).take(size).toList();
    final order = theme.order.items.take(size).toList();
    final solution = Matching(
      List.generate(size, (i) => i)..shuffle(random),
      List.generate(size, (i) => i)..shuffle(random),
    );

    String fill(String pattern, String item) => pattern.replaceAll('@', item);
    String lower(int facet, String item) =>
        // Colours, drinks and sports are common nouns; cities are not.
        facet == 1 && theme.a.title != 'City' ? item.toLowerCase() : item;
    String who(Thing t) => switch (t.facet) {
      0 => names[t.item],
      1 => fill(theme.a.who, lower(1, items[t.item])),
      _ => fill(theme.order.who, order[t.item]),
    };
    String does(Thing t, {bool not = false}) {
      final f = t.facet == 1 ? theme.a : theme.order;
      final item = t.facet == 1 ? lower(1, items[t.item]) : order[t.item];
      return fill(not ? f.doesNot : f.does, item);
    }

    String say(String s) => '${s[0].toUpperCase()}${s.substring(1)}.';

    final things = <Thing>[
      for (var f = 0; f < 3; f++)
        for (var i = 0; i < size; i++) (facet: f, item: i),
    ];
    final clues = <Clue>[
      for (final x in things)
        for (final y in things)
          if (x.facet < y.facet) ...[
            if (solution.same(x, y))
              Clue(say('${who(x)} ${does(y)}'), (m) => m.same(x, y), 3)
            else
              Clue(
                say('${who(x)} ${does(y, not: true)}'),
                (m) => !m.same(x, y),
                1,
              ),
          ],
      for (final x in things)
        for (final y in things)
          if (x.facet != 2 && y.facet != 2 && x != y && !solution.same(x, y))
            if (solution.rank(x) < solution.rank(y)) ...[
              Clue(
                say('${who(x)} ${theme.before} ${who(y)}'),
                (m) => m.rank(x) < m.rank(y),
                1,
              ),
              if (solution.rank(x) + 1 == solution.rank(y))
                Clue(
                  say('${who(x)} ${theme.rightBefore} ${who(y)}'),
                  (m) => m.rank(x) + 1 == m.rank(y),
                  2,
                ),
            ],
      // One or the other.
      for (final x in things.where((t) => t.facet == 0))
        for (final y in things.where((t) => t.facet != 0))
          for (final z in things.where((t) => t.facet == y.facet))
            if (y.item < z.item && (solution.same(x, y) || solution.same(x, z)))
              Clue(
                say('${who(x)} either ${does(y)} or ${does(z)}'),
                (m) => m.same(x, y) || m.same(x, z),
                1,
              ),
    ]..shuffle(random);

    // How many straight answers a level may give.
    final given = const [2, 1, 0, 0][difficulty.index];
    final kept = <Clue>[];
    var open = everyMatching(size);
    final ordered = [
      ...clues.where((c) => c.weight == 3).take(given),
      ...clues.where((c) => c.weight != 3),
      // Only reached if the others cannot settle it.
      ...clues.where((c) => c.weight == 3).skip(given),
    ];
    for (final clue in ordered) {
      final left = open.where(clue.holds).toList();
      // A clue that barely narrows things is clutter.
      if (left.length * 10 > open.length * 9 && open.length > 4) continue;
      if (left.length == open.length) continue;
      kept.add(clue);
      open = left;
      if (open.length == 1) break;
    }
    if (open.length > 1) {
      for (final clue in ordered) {
        final left = open.where(clue.holds).toList();
        if (left.length == open.length) continue;
        kept.add(clue);
        open = left;
        if (open.length == 1) break;
      }
    }
    // Drop whatever the rest already implies.
    final all = everyMatching(size);
    for (final clue in List.of(kept)) {
      final rest = kept.where((c) => c != clue).toList();
      if (all.where((m) => rest.every((c) => c.holds(m))).length == 1) {
        kept.remove(clue);
      }
    }
    return LogicPuzzle._(
      size: size,
      intro: theme.intro,
      facets: [('', names), (theme.a.title, items), (theme.order.title, order)],
      solution: solution,
      clues: kept..shuffle(random),
    );
  }

  /// Whether [x] and [y] belong together.
  bool belongs(Thing x, Thing y) => solution.same(x, y);
}

enum GridMark { none, no, yes }

typedef Pair = ({Thing row, Thing column});

class LogicGame {
  LogicGame(this.puzzle);

  LogicGame.restore(this.puzzle, Map<String, dynamic> json) {
    for (final MapEntry(:key, :value)
        in (json['marks'] as Map<String, dynamic>).entries) {
      final [a, b, c, d] = key.split(',').map(int.parse).toList();
      marks[(row: (facet: a, item: b), column: (facet: c, item: d))] =
          GridMark.values[value as int];
    }
    struck.addAll((json['struck'] as List).cast<int>());
    hints = json['hints'] as int;
    checks = json['checks'] as int;
  }

  final LogicPuzzle puzzle;
  final Map<Pair, GridMark> marks = {};

  /// Clues the player has crossed off.
  final Set<int> struck = {};
  int hints = 0;

  /// Full grids handed in wrong.
  int checks = 0;

  GridMark at(Pair p) => marks[p] ?? GridMark.none;

  /// The two blocks that hold the answer: people against each set.
  Iterable<Pair> get _answers sync* {
    for (var person = 0; person < puzzle.size; person++) {
      for (final f in [1, 2]) {
        for (var i = 0; i < puzzle.size; i++) {
          yield (row: (facet: 0, item: person), column: (facet: f, item: i));
        }
      }
    }
  }

  bool get isFull =>
      _answers.where((p) => at(p) == GridMark.yes).length == puzzle.size * 2;

  bool get isRight =>
      isFull &&
      _answers.every(
        (p) => (at(p) == GridMark.yes) == puzzle.belongs(p.row, p.column),
      );

  /// Blank, cross, ball, blank. A ball crosses out the rest of its block's
  /// row and column, and lifting it takes those crosses away again.
  void cycle(Pair p) {
    switch (at(p)) {
      case GridMark.none:
        marks[p] = GridMark.no;
      case GridMark.no:
        place(p);
      case GridMark.yes:
        marks.remove(p);
        for (final other in _rivals(p)) {
          if (at(other) == GridMark.no &&
              !_rivals(other).any((r) => at(r) == GridMark.yes)) {
            marks.remove(other);
          }
        }
    }
  }

  void place(Pair p) {
    for (final other in _rivals(p)) {
      marks[other] = GridMark.no;
    }
    marks[p] = GridMark.yes;
  }

  Iterable<Pair> _rivals(Pair p) sync* {
    for (var i = 0; i < puzzle.size; i++) {
      if (i != p.row.item) {
        yield (row: (facet: p.row.facet, item: i), column: p.column);
      }
      if (i != p.column.item) {
        yield (row: p.row, column: (facet: p.column.facet, item: i));
      }
    }
  }

  /// Removes the first wrong mark, or fills in one true pair. Returns where.
  (Pair, bool removed)? hint() {
    for (final MapEntry(key: p, value: mark) in marks.entries) {
      if (mark == GridMark.none) continue;
      if ((mark == GridMark.yes) != puzzle.belongs(p.row, p.column)) {
        hints++;
        marks.remove(p);
        return (p, true);
      }
    }
    for (final p in _answers) {
      if (puzzle.belongs(p.row, p.column) && at(p) != GridMark.yes) {
        hints++;
        place(p);
        return (p, false);
      }
    }
    return null;
  }

  double performance(Duration time, Difficulty d) {
    final par = const [120, 300, 480, 900][d.index];
    final over = (time.inSeconds / par - 1).clamp(0.0, 2.0);
    return (1 - 0.14 * hints - 0.1 * checks - 0.2 * over).clamp(0.1, 1.0);
  }

  Map<String, dynamic> toJson() => {
    'marks': {
      for (final MapEntry(key: p, value: m) in marks.entries)
        '${p.row.facet},${p.row.item},${p.column.facet},${p.column.item}':
            m.index,
    },
    'struck': struck.toList(),
    'hints': hints,
    'checks': checks,
  };
}
