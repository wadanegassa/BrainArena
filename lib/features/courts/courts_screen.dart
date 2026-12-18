import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/court.dart';
import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import '../../games/game_definition.dart';
import '../../games/registry.dart';
import '../../games/shell/game_host.dart';
import '../../progress/progress.dart';

/// Every game, grouped by skill. Each skill has one paint, so the page reads
/// as blocks of colour before a word of it is read.
class CourtsScreen extends ConsumerStatefulWidget {
  const CourtsScreen({super.key});

  @override
  ConsumerState<CourtsScreen> createState() => _CourtsScreenState();
}

class _CourtsScreenState extends ConsumerState<CourtsScreen> {
  GameCategory? _only;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final progress = ref.watch(progressProvider);
    return PageBody(
      maxWidth: 1040,
      children: [
        Semantics(
          header: true,
          child: Text('Courts', style: ArenaType.display),
        ),
        const SizedBox(height: 6),
        Text(
          '${games.length} games, at any level, as often as you like.',
          style: ArenaType.body.copyWith(color: c.muted),
        ),
        const SizedBox(height: 18),
        Wrap(
          spacing: 6,
          runSpacing: 8,
          children: [
            _Chip(
              'All',
              selected: _only == null,
              onTap: () => setState(() => _only = null),
            ),
            for (final category in GameCategory.values)
              _Chip(
                category.label,
                paint: gamesIn(category).first.court.paint,
                selected: _only == category,
                onTap: () =>
                    setState(() => _only = _only == category ? null : category),
              ),
          ],
        ),
        const SizedBox(height: 24),
        for (final category in GameCategory.values)
          if (_only == null || _only == category)
            _CategoryBlock(category, progress),
      ],
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip(
    this.text, {
    required this.selected,
    required this.onTap,
    this.paint,
  });

  final String text;
  final Color? paint;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    return Pressable(
      label: text,
      selected: selected,
      onTap: onTap,
      child: AnimatedContainer(
        duration: context.motion(160),
        constraints: const BoxConstraints(minHeight: 44, minWidth: 56),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: ShapeDecoration(
          color: selected ? c.ink : c.raised,
          shape: const StadiumBorder(),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (paint != null) ...[
              Container(width: 12, height: 12, color: paint),
              const SizedBox(width: 6),
            ],
            Text(
              text,
              style: ArenaType.small.copyWith(
                fontWeight: FontWeight.w600,
                color: selected ? c.ground : c.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CategoryBlock extends StatelessWidget {
  const _CategoryBlock(this.category, this.progress);

  final GameCategory category;
  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final members = gamesIn(category);
    final columns = isWide(context) ? 4 : 2;
    return Padding(
      padding: const EdgeInsets.only(bottom: 26),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(category.label, style: ArenaType.title),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < members.length; i += columns)
            Padding(
              padding: const EdgeInsets.only(bottom: 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (var k = i; k < i + columns; k++) ...[
                    if (k > i) const SizedBox(width: 14),
                    Expanded(
                      child: k < members.length
                          ? _GameCard(members[k], progress)
                          : const SizedBox.shrink(),
                    ),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _GameCard extends StatelessWidget {
  const _GameCard(this.game, this.progress);

  final GameDefinition game;
  final Progress progress;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final stats = progress.statsFor(game.id);
    final tag = 'courts-${game.id}';
    return Pressable(
      scale: 0.98,
      onTap: () => context.push(GameHost.path(game, from: tag)),
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 1.18,
              child: Hero(
                tag: tag,
                child: Court(style: game.court, inset: 8, centred: true),
              ),
            ),
            const SizedBox(height: 8),
            Text(game.name, style: ArenaType.heading),
            const SizedBox(height: 1),
            Text(game.tagline, style: ArenaType.small.copyWith(color: c.muted)),
            const SizedBox(height: 3),
            if (stats.plays > 0)
              Text('Rating ${stats.rating}', style: ArenaType.small)
            else
              Row(
                children: [
                  Container(
                    width: 9,
                    height: 9,
                    margin: const EdgeInsets.only(right: 6),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.ball,
                      border: Border.all(color: c.ink),
                    ),
                  ),
                  Text('New', style: ArenaType.small),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
