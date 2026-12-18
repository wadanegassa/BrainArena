import 'dart:math';

import 'package:brain_arena/games/chess_puzzles/chess_engine.dart';
import 'package:brain_arena/games/chess_puzzles/puzzle_set.dart';
import 'package:brain_arena/games/first_touch/touch_engine.dart';
import 'package:brain_arena/games/game_definition.dart';
import 'package:brain_arena/games/memory_match/match_engine.dart';
import 'package:brain_arena/games/sequence_master/sequence_engine.dart';
import 'package:brain_arena/games/spot_difference/difference_engine.dart';
import 'package:brain_arena/games/words/rally_engine.dart';
import 'package:brain_arena/games/words/search_engine.dart';
import 'package:brain_arena/games/words/word_lists.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Memory Match', () {
    test('a perfect memory always wins with turns to spare', () {
      for (final d in Difficulty.values) {
        for (var seed = 0; seed < 40; seed++) {
          final g = MatchGame(d, seed);
          expect(g.cards.length, g.columns * g.rows);
          final seen = <int, int>{}; // picture -> card
          final fresh = List.generate(g.cards.length, (i) => i);
          while (!g.isOver) {
            // A pair already seen?
            final a = fresh.removeLast();
            if (g.found.contains(a)) continue;
            g.flip(a);
            final known = seen[g.cards[a]];
            if (known != null) {
              expect(g.flip(known), Flip.match);
              continue;
            }
            seen[g.cards[a]] = a;
            var b = fresh.removeLast();
            while (g.found.contains(b)) {
              b = fresh.removeLast();
            }
            if (g.flip(b) == Flip.match) continue;
            g.cover();
            final mate = seen[g.cards[b]];
            if (mate != null) {
              g
                ..flip(mate)
                ..flip(b);
            } else {
              seen[g.cards[b]] = b;
            }
          }
          expect(g.won, isTrue, reason: '$d $seed');
          expect(g.performance, greaterThan(0.6));
        }
      }
    });

    test('running out of turns loses; missed cards swap only on Master', () {
      for (final d in [Difficulty.easy, Difficulty.master]) {
        final g = MatchGame(d, 2);
        final b = [
          for (var i = 1; i < g.cards.length; i++) i,
        ].firstWhere((i) => g.cards[i] != g.cards[0]);
        while (!g.isOver) {
          g.flip(0);
          expect(g.flip(b), Flip.miss);
          expect(g.flip(b), Flip.ignored);
          g.cover();
          if (g.turns == 1) expect(g.places[0] == b, d == Difficulty.master);
        }
        expect(g.won, isFalse);
        expect(g.left, 0);
      }
    });
  });

  group('Sequence Master', () {
    test('every row has four different options, one of them right', () {
      for (final d in Difficulty.values) {
        for (var seed = 0; seed < 60; seed++) {
          final g = SequenceGame(d, seed);
          while (!g.isOver) {
            final r = g.round;
            expect(r.options.toSet(), hasLength(4), reason: r.rule);
            expect(r.options, contains(r.answer));
            expect(r.shown.length, greaterThanOrEqualTo(4));
            expect([...r.shown, r.answer].every((n) => n > 0), isTrue);
            expect(r.answer, lessThan(2000));
            g
              ..answer(r.answer, 1)
              ..advance();
          }
          expect((g.won, g.correct, g.performance), (true, 10, 1.0));
        }
      }
    });

    test('three misses end it, and time running out is a miss', () {
      final g = SequenceGame(Difficulty.easy, 1);
      for (var i = 0; i < 3; i++) {
        expect(g.answer(null, 0), 0);
        if (i < 2) g.advance();
      }
      expect((g.isOver, g.won), (true, false));
    });
  });

  group('Spot the Difference', () {
    test('exactly the marked patches differ', () {
      bool same(SceneItem? a, SceneItem? b) => a == null || b == null
          ? a == b
          : a.mark == b.mark &&
                a.tone == b.tone &&
                a.eighths == b.eighths &&
                a.scale == b.scale &&
                a.dx == b.dx &&
                a.dy == b.dy;
      for (final d in Difficulty.values) {
        for (var seed = 0; seed < 200; seed++) {
          final s = ScenePair.random(Random(seed), d);
          final differ = {
            for (var i = 0; i < s.left.length; i++)
              if (!same(s.left[i], s.right[i])) i,
          };
          expect(differ, s.changed);
          expect(differ, hasLength(ScenePair.changes(d)));
          // A turned ball would be a difference nobody can see.
          for (final i in differ) {
            final (a, b) = (s.left[i]!, s.right[i]);
            if (b == null || a.eighths == b.eighths) continue;
            expect([Mark.ball, Mark.ring], isNot(contains(a.mark)));
          }
        }
      }
    });

    test('finding everything in five rounds wins', () {
      final g = DifferenceGame(Difficulty.hard, 1);
      while (!g.isOver) {
        final all = g.scene.changed.toList();
        for (final p in all) {
          final last = p == all.last;
          expect(g.tap(p, 0.5), last ? Spotting.complete : Spotting.hit);
          expect(g.tap(p, 0.5), Spotting.ignored);
        }
        g.advance();
      }
      expect((g.won, g.performance), (true, 1.0));
    });
  });

  group('First Touch', () {
    test('serves are touchable, and the call flips only on Hard and up', () {
      for (final d in Difficulty.values) {
        var flips = 0;
        var empty = 0;
        for (var seed = 0; seed < 20; seed++) {
          final g = TouchGame(d, seed);
          while (!g.isOver) {
            if (g.callChanges) flips++;
            final s = g.serve;
            expect(s.solid.intersection(s.hollow), isEmpty);
            expect(s.solid.length + s.hollow.length, greaterThan(0));
            if (s.targets.isEmpty) {
              empty++;
              expect(g.expire(), Touch.right);
            } else {
              expect(
                g.touch(s.targets.single, const Duration(milliseconds: 150)),
                Touch.right,
              );
            }
            g.advance();
          }
          expect(g.won, isTrue);
          expect(g.performance, greaterThan(0.95));
        }
        expect(flips > 0, d.index >= Difficulty.hard.index);
        expect(empty > 0, d != Difficulty.easy);
      }
    });

    test('touching the wrong ball or missing the right one is a fault', () {
      final g = TouchGame(Difficulty.master, 3);
      while (!g.isOver) {
        final wrong = [
          for (var i = 0; i < 12; i++) i,
        ].firstWhere((i) => !g.serve.targets.contains(i));
        expect(g.touch(wrong, Duration.zero), Touch.fault);
        g.advance();
      }
      expect(
        (g.won, g.faults, g.performance, g.reaction),
        (false, 30, 0, null),
      );
    });
  });

  group('Words', () {
    test('lists are clean: no repeats, anagrams, palindromes or nesting', () {
      for (final t in wordThemes) {
        expect(t.words, hasLength(16), reason: t.name);
        final sorted = <String>{};
        for (final w in t.words) {
          expect(w, matches(RegExp(r'^[A-Z]{4,9}$')), reason: t.name);
          expect(w.split('').reversed.join(), isNot(w));
          expect(sorted.add((w.split('')..sort()).join()), isTrue, reason: w);
          for (final o in t.words) {
            final back = o.split('').reversed.join();
            if (o != w) {
              expect(o.contains(w) || back.contains(w), isFalse, reason: w);
            }
          }
        }
      }
      // Across themes the same letters must mean the same word.
      final byLetters = <String, String>{};
      for (final w in wordThemes.expand((t) => t.words)) {
        final key = (w.split('')..sort()).join();
        expect(byLetters.putIfAbsent(key, () => w), w);
      }
    });

    test('every word can be found, forwards or backwards', () {
      for (final d in Difficulty.values) {
        for (var seed = 0; seed < 40; seed++) {
          final s = WordSearch.generate(d, seed);
          expect(s.letters, hasLength(s.side * s.side));
          for (final (i, run) in s.places.indexed) {
            expect(s.read(run), s.words[i]);
            expect(s.between(run.first, run.last), run);
            expect(s.match(run), i);
            expect(s.match(run.reversed.toList()), i);
          }
          expect(s.match([0]), -1);
        }
      }
    });

    test('a crooked drag snaps to the nearest straight line', () {
      final s = WordSearch.generate(Difficulty.easy, 1);
      expect(s.between(0, 8 + 5), [0, 1, 2, 3, 4, 5]);
      expect(s.between(0, 4 * 8 + 5), [0, 9, 18, 27, 36, 45]);
      expect(s.between(9, 9), [9]);
    });

    test('rally accepts the word, rejects a jumble, and hints lead on', () {
      for (final d in Difficulty.values) {
        final g = RallyGame(d, 5);
        while (!g.isOver) {
          final w = g.current;
          expect(w.letters.join(), isNot(w.word));
          while (g.typed.length < w.word.length - 1) {
            g.hint();
            expect(w.word, startsWith(g.typed));
          }
          final used = g.hints;
          g.hint();
          expect(g.hints, used, reason: 'the last letter is never given');
          final last = [
            for (var i = 0; i < w.word.length; i++) i,
          ].firstWhere((i) => !g.picked.contains(i));
          expect(g.pick(last, 1), Spell.right);
          g.advance();
        }
        expect((g.won, g.solved), (true, 10));
      }
    });
  });

  group('Chess', () {
    int perft(ChessPosition p, int depth) => depth == 0
        ? 1
        : p.legalMoves.fold(0, (n, m) => n + perft(p.play(m), depth - 1));

    // Known node counts, the standard check of a rules engine.
    test('move generation matches the published counts', () {
      final start = ChessPosition.parse(
        'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w',
      );
      expect(
        [perft(start, 1), perft(start, 2), perft(start, 3)],
        [20, 400, 8902],
      );
      // Pins, checks, en passant and promotions, without castling.
      final ending = ChessPosition.parse('8/2p5/3p4/KP5r/1R3p1k/8/4P1P1/8 w');
      expect(
        [for (var i = 1; i < 5; i++) perft(ending, i)],
        [14, 191, 2812, 43238],
      );
    });

    // Re-proves every puzzle that ships, split so the parts run side by side.
    for (final (name, set, moves) in [
      ('in one', matesInOne, 1),
      ('in two', matesInTwo, 2),
      ('quiet', quietMates, 2),
    ]) {
      test('every mate $name has exactly one solution', () {
        expect(set.length, greaterThanOrEqualTo(30));
        expect(set.toSet(), hasLength(set.length));
        for (final fen in set) {
          final p = ChessPosition.parse(fen);
          final keys = p.keys(moves);
          expect(keys, hasLength(1), reason: fen);
          expect(keys.single.promotion, 0);
          expect(p.toFen(), fen);
          if (moves == 1) continue;
          expect(p.canMate(1), isFalse, reason: fen);
          final after = p.play(keys.single);
          expect(after.inCheck, name == 'in two', reason: fen);
          final reply = after.toughestReply()!;
          expect(after.play(reply).keys(1), isNotEmpty);
        }
      });
    }
  });
}
