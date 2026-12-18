import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/game_feel.dart';
import '../games/registry.dart';
import '../progress/daily.dart';
import '../progress/play_record.dart';
import '../progress/progress.dart';
import 'database.dart';
import 'progress_repository.dart';
import 'settings.dart';

final nowProvider = Provider<DateTime Function()>((_) => DateTime.now);

final databaseProvider = Provider<ArenaDatabase>((ref) {
  final db = ArenaDatabase();
  ref.onDispose(db.close);
  return db;
});

final repositoryProvider = Provider<ProgressRepository>(
  (ref) => ProgressRepository(
    ref.watch(databaseProvider),
    now: ref.watch(nowProvider),
  ),
);

/// The current day. Moves on at midnight and when the app comes back.
final todayProvider = NotifierProvider<TodayNotifier, Day>(TodayNotifier.new);

class TodayNotifier extends Notifier<Day> {
  Timer? _midnight;

  @override
  Day build() {
    final lifecycle = AppLifecycleListener(onResume: _refresh);
    ref.onDispose(() {
      lifecycle.dispose();
      _midnight?.cancel();
    });
    final now = ref.watch(nowProvider)();
    _arm(now);
    return Day.of(now);
  }

  void _refresh() {
    final now = ref.read(nowProvider)();
    _arm(now);
    state = Day.of(now);
  }

  void _arm(DateTime now) {
    _midnight?.cancel();
    final next = DateTime(now.year, now.month, now.day + 1);
    _midnight = Timer(
      next.difference(now) + const Duration(seconds: 1),
      _refresh,
    );
  }
}

final recordsProvider = StreamProvider<List<PlayRecord>>(
  (ref) => ref.watch(repositoryProvider).watchRecords(),
);

final progressProvider = Provider<Progress>(
  (ref) => Progress.from(
    ref.watch(recordsProvider).value ?? const [],
    ref.watch(todayProvider),
  ),
);

final unlocksProvider = StreamProvider<Map<String, DateTime>>(
  (ref) => ref.watch(repositoryProvider).watchUnlocks(),
);

final savesProvider = StreamProvider<List<SavedRun>>(
  (ref) => ref.watch(repositoryProvider).watchSaves(),
);

final circuitProvider = Provider<DailyCircuit>(
  (ref) => DailyCircuit.forDay(ref.watch(todayProvider), [
    for (final g in games) g.id,
  ]),
);

final gameFeelProvider = Provider<GameFeel>((ref) {
  final feel = GameFeel();
  ref.listen(settingsProvider, fireImmediately: true, (_, s) {
    feel
      ..sound = s.sound
      ..haptics = s.haptics;
  });
  ref.onDispose(feel.dispose);
  return feel;
});
