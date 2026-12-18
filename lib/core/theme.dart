import 'package:flutter/material.dart';

/// Neutral colours. Saturated colour belongs to the courts alone, so that
/// wherever paint appears, there is something to play.
@immutable
class ArenaColors extends ThemeExtension<ArenaColors> {
  const ArenaColors({
    required this.ground,
    required this.surface,
    required this.raised,
    required this.ink,
    required this.muted,
    required this.line,
    required this.ball,
    required this.danger,
    required this.good,
  });

  /// Page background.
  final Color ground;
  final Color surface;
  final Color raised;
  final Color ink;
  final Color muted;
  final Color line;

  /// The yellow of the ball: streaks, ratings, rewards. Never body text.
  final Color ball;
  final Color danger;
  final Color good;

  static const light = ArenaColors(
    ground: Color(0xFFE7ECEB),
    surface: Color(0xFFF8FAFA),
    raised: Color(0xFFD9E0DF),
    ink: Color(0xFF13201F),
    muted: Color(0xFF50605E),
    line: Color(0xFFC5CFCD),
    ball: Color(0xFFFFC62E),
    danger: Color(0xFFB3261E),
    good: Color(0xFF0B6B5D),
  );

  static const dark = ArenaColors(
    ground: Color(0xFF0D1615),
    surface: Color(0xFF172321),
    raised: Color(0xFF233230),
    ink: Color(0xFFEDF3F2),
    muted: Color(0xFF9CADAA),
    line: Color(0xFF30413E),
    ball: Color(0xFFFFC62E),
    danger: Color(0xFFFF8A7A),
    good: Color(0xFF5CC9B5),
  );

  @override
  ArenaColors copyWith() => this;

  @override
  ArenaColors lerp(ArenaColors? other, double t) {
    if (other == null) return this;
    Color mix(Color a, Color b) => Color.lerp(a, b, t)!;
    return ArenaColors(
      ground: mix(ground, other.ground),
      surface: mix(surface, other.surface),
      raised: mix(raised, other.raised),
      ink: mix(ink, other.ink),
      muted: mix(muted, other.muted),
      line: mix(line, other.line),
      ball: mix(ball, other.ball),
      danger: mix(danger, other.danger),
      good: mix(good, other.good),
    );
  }
}

/// One variable family, worked hard: wide and heavy for names, condensed and
/// tabular for numbers, regular for reading.
abstract final class ArenaType {
  static TextStyle _style(
    double size,
    int weight,
    double width, {
    double height = 1.2,
    double spacing = 0,
    bool tabular = false,
  }) => TextStyle(
    fontFamily: 'Archivo',
    fontSize: size,
    height: height,
    letterSpacing: spacing,
    fontWeight: FontWeight.values[(weight ~/ 100 - 1).clamp(0, 8)],
    fontVariations: [
      FontVariation('wght', weight.toDouble()),
      FontVariation('wdth', width),
    ],
    fontFeatures: tabular ? const [FontFeature.tabularFigures()] : null,
  );

  static final display = _style(38, 800, 118, height: 1.0, spacing: -1);
  static final title = _style(24, 800, 114, height: 1.08, spacing: -0.4);

  /// What a game is asking for right now.
  static final prompt = _style(20, 780, 112, height: 1.15, spacing: -0.2);
  static final heading = _style(17, 700, 108, height: 1.2);
  static final body = _style(15, 440, 100, height: 1.42);
  static final bodyStrong = _style(15, 650, 100, height: 1.35);
  static final small = _style(13, 500, 100, height: 1.35);
  static final button = _style(16, 700, 106, height: 1.1);

  /// Scoreboard figures.
  static TextStyle score(double size) =>
      _style(size, 800, 76, height: 1, tabular: true);

  /// Figures sitting in cells and keypads.
  static TextStyle digit(double size, {int weight = 600}) =>
      _style(size, weight, 100, height: 1, tabular: true);
}

ThemeData arenaTheme(Brightness brightness) {
  final c = brightness == Brightness.light
      ? ArenaColors.light
      : ArenaColors.dark;
  return ThemeData(
    brightness: brightness,
    fontFamily: 'Archivo',
    scaffoldBackgroundColor: c.ground,
    colorScheme: ColorScheme(
      brightness: brightness,
      primary: c.ink,
      onPrimary: c.ground,
      secondary: c.ink,
      onSecondary: c.ground,
      error: c.danger,
      onError: c.ground,
      surface: c.surface,
      onSurface: c.ink,
    ),
    textTheme: TextTheme(
      bodyLarge: ArenaType.body,
      bodyMedium: ArenaType.body,
    ).apply(bodyColor: c.ink, displayColor: c.ink),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
    extensions: [c],
  );
}

extension ArenaContext on BuildContext {
  ArenaColors get arena => Theme.of(this).extension<ArenaColors>()!;

  /// Honour the system's "remove animations" setting.
  bool get calm => MediaQuery.disableAnimationsOf(this);
  Duration motion(int ms) => calm ? Duration.zero : Duration(milliseconds: ms);
}
