import 'dart:io';

import 'package:brain_arena/app.dart';
import 'package:brain_arena/core/game_feel.dart';
import 'package:brain_arena/data/database.dart';
import 'package:brain_arena/data/providers.dart';
import 'package:brain_arena/data/settings.dart';
import 'package:brain_arena/games/game_definition.dart';
import 'package:brain_arena/progress/play_record.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';

/// A Friday.
final testNow = DateTime(2026, 12, 18, 9, 30);

PlayRecord play(
  String gameId, {
  String day = '2026-12-18',
  Difficulty difficulty = Difficulty.easy,
  bool won = true,
  int score = 100,
  double performance = 0.8,
  int xp = 30,
  bool daily = false,
  Map<String, int> metrics = const {},
}) => PlayRecord(
  id: '$gameId$day$score$daily',
  gameId: gameId,
  difficulty: difficulty,
  won: won,
  score: score,
  performance: performance,
  xp: xp,
  duration: const Duration(minutes: 2),
  day: Day.tryParse(day)!,
  dailyDay: daily ? Day.tryParse(day) : null,
  playedAt: DateTime.parse('${day}T09:00:00'),
  metrics: metrics,
);

ArenaDatabase memoryDatabase() => ArenaDatabase(
  DatabaseConnection(NativeDatabase.memory(), closeStreamsSynchronously: true),
);

Future<void> loadFonts() async {
  final archivo = FontLoader('Archivo')
    ..addFont(rootBundle.load('assets/fonts/Archivo.ttf'));
  final flutter = Platform.environment['FLUTTER_ROOT'];
  final icons = FontLoader('MaterialIcons')
    ..addFont(
      File(
        '$flutter/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
      ).readAsBytes().then((b) => ByteData.sublistView(b)),
    );
  await Future.wait([archivo.load(), icons.load()]);
}

/// The whole app on an in-memory database, at a fixed moment.
Future<ProviderContainer> pumpApp(
  WidgetTester tester, {
  bool onboarded = true,
  ThemeMode theme = ThemeMode.light,
  Size size = const Size(393, 852),
  double textScale = 1,
  Future<void> Function(ArenaDatabase db)? seed,
}) async {
  tester.view
    ..physicalSize = size * 2
    ..devicePixelRatio = 2;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);

  SharedPreferencesAsyncPlatform.instance =
      InMemorySharedPreferencesAsync.withData({
        'onboarded': onboarded,
        'theme': theme.name,
        'name': 'Sam',
      });
  final prefs = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(
      allowList: SettingsNotifier.keys,
    ),
  );
  final db = memoryDatabase();
  // Not awaited: after a failed test, waiting on open streams would hang.
  addTearDown(() => db.close().ignore());
  if (seed != null) await tester.runAsync(() => seed(db));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        preferencesProvider.overrideWithValue(prefs),
        databaseProvider.overrideWithValue(db),
        nowProvider.overrideWithValue(() => testNow),
        gameFeelProvider.overrideWithValue(SilentFeel()),
      ],
      child: const BrainArenaApp(),
    ),
  );
  final container = ProviderScope.containerOf(
    tester.element(find.byType(BrainArenaApp)),
  );
  await settle(tester);
  return container;
}

/// Lets real database work and animations finish. `pumpAndSettle` would wait
/// forever on a game clock.
Future<void> settle(WidgetTester tester, [int rounds = 6]) async {
  for (var i = 0; i < rounds; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 5)),
    );
    await tester.pump(const Duration(milliseconds: 250));
  }
}

/// Scrolls the page on screen until [finder] can be tapped.
Future<void> reveal(WidgetTester tester, Finder finder) async {
  for (var i = 0; i < 30 && finder.hitTestable().evaluate().isEmpty; i++) {
    final page = find
        .byWidgetPredicate((w) => w is Scrollable && w.axis == Axis.vertical)
        .hitTestable();
    if (page.evaluate().isEmpty) break;
    await tester.drag(page.first, const Offset(0, -120));
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> insertPlay(ArenaDatabase db, PlayRecord r) => db
    .into(db.sessions)
    .insert(
      SessionsCompanion.insert(
        id: r.id,
        gameId: r.gameId,
        difficulty: r.difficulty.index,
        won: r.won,
        score: r.score,
        performance: r.performance,
        xp: r.xp,
        durationMs: r.duration.inMilliseconds,
        day: r.day.iso,
        dailyDay: Value(r.dailyDay?.iso),
        playedAt: r.playedAt,
      ),
    );

/// Some boards are generated on another isolate, in real time.
Future<void> waitForBoard(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 50));
  for (var i = 0; i < 200; i++) {
    if (i > 1 && find.text('Setting the board').evaluate().isEmpty) return;
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 20));
  }
}
