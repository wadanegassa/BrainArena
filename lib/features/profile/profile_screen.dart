import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import '../../data/settings.dart';
import '../../games/game_definition.dart';
import '../../games/registry.dart';
import '../../games/shell/results.dart';
import '../../progress/achievements.dart';
import '../../progress/progress.dart';
import 'activity_chart.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.arena;
    final progress = ref.watch(progressProvider);
    final name = ref.watch(settingsProvider.select((s) => s.name));
    final unlocks = ref.watch(unlocksProvider).value ?? const {};
    final level = progress.level;
    final minutes = progress.timePlayed.inMinutes;

    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(top: 36, bottom: 14),
      child: Semantics(
        header: true,
        child: Text(title, style: ArenaType.title),
      ),
    );

    return PageBody(
      maxWidth: 1040,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Semantics(
                header: true,
                child: Text(
                  name.isEmpty ? 'You' : name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: ArenaType.display,
                ),
              ),
            ),
            RoundIconButton(
              Icons.settings_rounded,
              label: 'Settings',
              background: c.raised,
              onTap: () => context.push('/settings'),
            ),
          ],
        ),
        const SizedBox(height: 18),
        Row(
          children: [
            Expanded(
              child: Text(
                'Level ${level.number}, ${level.title}',
                style: ArenaType.heading,
              ),
            ),
            Text(
              '${level.into} of ${level.needed} XP',
              style: ArenaType.small.copyWith(color: c.muted),
            ),
          ],
        ),
        const SizedBox(height: 10),
        LevelBar(to: level.fraction),
        const SizedBox(height: 26),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Stat('Games', formatNumber(progress.records.length)),
            _Stat(
              'Time played',
              minutes < 60
                  ? '${minutes}m'
                  : '${minutes ~/ 60}h ${minutes % 60}m',
            ),
            _Stat('Best streak', plural(progress.streak.best, 'day')),
          ],
        ),
        TwoColumns(
          main: [
            if (progress.records.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 36),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Your records start here', style: ArenaType.title),
                    const SizedBox(height: 8),
                    Text(
                      'Finish a game and this page fills with ratings, best '
                      'scores and your playing history.',
                      style: ArenaType.body.copyWith(color: c.muted),
                    ),
                    const SizedBox(height: 18),
                    ArenaButton(
                      "Go to today's circuit",
                      onTap: () => context.go('/'),
                    ),
                  ],
                ),
              )
            else ...[
              section('Skills'),
              for (final category in GameCategory.values)
                _SkillRow(category, progress),
              Text(
                'Out of 100, averaged over the games you have played in each '
                'skill. Your best recent games count, and harder levels count '
                'for more.',
                style: ArenaType.small.copyWith(color: c.muted),
              ),
              section('Last twelve weeks'),
              ActivityChart(progress),
              section('Best scores'),
              _BestScores(progress),
              const SizedBox(height: 18),
              ArenaButton(
                'Playing history',
                quiet: true,
                onTap: () => context.push('/history'),
              ),
            ],
          ],
          side: [
            section('Achievements'),
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Text(
                '${achievements.where((a) => unlocks.containsKey(a.id)).length} '
                'of ${achievements.length} earned',
                style: ArenaType.body.copyWith(color: c.muted),
              ),
            ),
            // What is within reach comes first, what is done comes last.
            ShowMore(
              first: 8,
              noun: 'achievements',
              children: [
                for (final a in [
                  ...achievements.where((a) => !unlocks.containsKey(a.id)),
                  ...achievements.where((a) => unlocks.containsKey(a.id)),
                ])
                  _AchievementRow(
                    a,
                    value: a.valueIn(progress),
                    unlocked: unlocks.containsKey(a.id),
                  ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Expanded(
    child: MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(value, style: ArenaType.score(34)),
            ),
          ),
          const SizedBox(height: 3),
          Text(
            label,
            style: ArenaType.small.copyWith(color: context.arena.muted),
          ),
        ],
      ),
    ),
  );
}

class _SkillRow extends StatelessWidget {
  const _SkillRow(this.category, this.progress);
  final GameCategory category;
  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final all = gamesIn(category);
    final played = [
      for (final g in all)
        if (progress.statsFor(g.id).plays > 0) g,
    ];
    final rating = played.isEmpty
        ? 0
        : (played.fold(0, (s, g) => s + progress.statsFor(g.id).rating) /
                  played.length)
              .round();
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      text: category.label,
                      style: ArenaType.bodyStrong,
                      children: [
                        TextSpan(
                          text: '  ${played.length} of ${all.length} games',
                          style: ArenaType.small.copyWith(color: c.muted),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  played.isEmpty ? 'Not played' : '$rating',
                  style: played.isEmpty
                      ? ArenaType.small.copyWith(color: c.muted)
                      : ArenaType.score(24),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Container(
              height: 8,
              alignment: Alignment.centerLeft,
              color: c.raised,
              child: FractionallySizedBox(
                widthFactor: rating / 100,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: all.first.court.paint,
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(4),
                    ),
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BestScores extends StatefulWidget {
  const _BestScores(this.progress);
  final Progress progress;

  @override
  State<_BestScores> createState() => _BestScoresState();
}

class _BestScoresState extends State<_BestScores> {
  static const _few = 8;
  bool _all = false;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final progress = widget.progress;
    // The games you play most come first.
    final played = [
      for (final g in games)
        if (progress.statsFor(g.id).plays > 0) g,
    ];
    final order = {for (final (i, g) in played.indexed) g.id: i};
    played.sort((a, b) {
      final by = progress.statsFor(b.id).plays - progress.statsFor(a.id).plays;
      return by != 0 ? by : order[a.id]! - order[b.id]!;
    });
    final shown = _all ? played : played.take(_few);
    Widget cell(String text, TextStyle style, {bool first = false}) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: first ? Alignment.centerLeft : Alignment.centerRight,
        child: Text(text, style: style),
      ),
    );
    final muted = ArenaType.small.copyWith(color: c.muted);
    return Column(
      children: [
        Table(
          columnWidths: const {0: FlexColumnWidth(1.9)},
          border: TableBorder(horizontalInside: BorderSide(color: c.line)),
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          children: [
            TableRow(
              children: [
                cell('Game', muted, first: true),
                for (final d in Difficulty.values) cell(d.label, muted),
              ],
            ),
            for (final g in shown)
              TableRow(
                children: [
                  cell(g.name, ArenaType.bodyStrong, first: true),
                  for (final d in Difficulty.values)
                    switch (progress.statsFor(g.id).best[d]) {
                      final best? => cell(
                        formatNumber(best),
                        ArenaType.score(19),
                      ),
                      null => Semantics(label: 'none', child: cell('–', muted)),
                    },
                ],
              ),
          ],
        ),
        if (played.length > _few)
          _MoreButton(
            _all ? 'Show fewer' : 'Show all ${played.length} games',
            onTap: () => setState(() => _all = !_all),
          ),
      ],
    );
  }
}

/// The first few of a long list, and a way to the rest.
class ShowMore extends StatefulWidget {
  const ShowMore({
    super.key,
    required this.first,
    required this.noun,
    required this.children,
  });

  final int first;
  final String noun;
  final List<Widget> children;

  @override
  State<ShowMore> createState() => _ShowMoreState();
}

class _ShowMoreState extends State<ShowMore> {
  bool _all = false;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      ..._all ? widget.children : widget.children.take(widget.first),
      if (widget.children.length > widget.first)
        _MoreButton(
          _all
              ? 'Show fewer'
              : 'Show all ${widget.children.length} ${widget.noun}',
          onTap: () => setState(() => _all = !_all),
        ),
    ],
  );
}

class _MoreButton extends StatelessWidget {
  const _MoreButton(this.text, {required this.onTap});
  final String text;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Pressable(
    onTap: onTap,
    child: Container(
      constraints: const BoxConstraints(minHeight: 48),
      alignment: Alignment.center,
      child: Text(text, style: ArenaType.bodyStrong),
    ),
  );
}

class _AchievementRow extends StatelessWidget {
  const _AchievementRow(this.a, {required this.value, required this.unlocked});
  final Achievement a;
  final int value;
  final bool unlocked;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    return MergeSemantics(
      child: Semantics(
        label: unlocked ? 'Earned' : 'Not earned yet',
        child: Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: Row(
            children: [
              // The ball fills up as the goal gets closer.
              SizedBox.square(
                dimension: 34,
                child: CustomPaint(
                  painter: _BallMeter(
                    unlocked ? 1 : value / a.target,
                    c.ball,
                    unlocked ? c.ball : c.muted,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(a.name, style: ArenaType.heading),
                    Text(
                      a.goal,
                      style: ArenaType.small.copyWith(color: c.muted),
                    ),
                  ],
                ),
              ),
              if (!unlocked && a.target > 1)
                Text(
                  '$value/${a.target}',
                  style: ArenaType.score(20).copyWith(color: c.muted),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BallMeter extends CustomPainter {
  _BallMeter(this.level, this.fill, this.rim);
  final double level;
  final Color fill;
  final Color rim;

  @override
  void paint(Canvas canvas, Size size) {
    final circle = Offset.zero & size;
    canvas
      ..save()
      ..clipPath(Path()..addOval(circle))
      ..drawRect(
        Rect.fromLTRB(
          0,
          size.height * (1 - level.clamp(0.0, 1.0)),
          size.width,
          size.height,
        ),
        Paint()..color = fill,
      )
      ..restore()
      ..drawOval(
        circle.deflate(0.75),
        Paint()
          ..color = rim
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
  }

  @override
  bool shouldRepaint(_BallMeter old) =>
      old.level != level || old.fill != fill || old.rim != rim;
}
