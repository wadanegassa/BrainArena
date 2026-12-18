import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import '../../games/registry.dart';
import '../../progress/play_record.dart';
import '../../progress/scoring.dart';
import '../names.dart';

class HistoryScreen extends ConsumerWidget {
  const HistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.arena;
    final progress = ref.watch(progressProvider);
    final records = progress.records;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                const SubpageHeader('History'),
                Expanded(
                  child: records.isEmpty
                      ? Center(
                          child: Text(
                            'Finished games show up here.',
                            style: ArenaType.body.copyWith(color: c.muted),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.fromLTRB(20, 0, 20, 32),
                          itemCount: records.length,
                          itemBuilder: (context, i) {
                            // Newest first.
                            final at = records.length - 1 - i;
                            final r = records[at];
                            final startsDay =
                                i == 0 || records[at + 1].day != r.day;
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                if (startsDay)
                                  Padding(
                                    padding: EdgeInsets.only(
                                      top: i == 0 ? 4 : 22,
                                      bottom: 6,
                                    ),
                                    child: Text(
                                      dayLabel(r.day, progress.today),
                                      style: ArenaType.small.copyWith(
                                        color: c.muted,
                                      ),
                                    ),
                                  ),
                                _HistoryRow(r),
                              ],
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow(this.r);
  final PlayRecord r;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    final game = gameById(r.gameId);
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 9),
        child: Row(
          children: [
            Container(
              width: 10,
              height: 36,
              color: game?.court.paint ?? c.muted,
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(game?.name ?? 'Retired game', style: ArenaType.heading),
                  Text(
                    '${r.difficulty.label}'
                    '${r.dailyDay == null ? '' : ' circuit'}, '
                    '${formatClock(r.duration)}',
                    style: ArenaType.small.copyWith(color: c.muted),
                  ),
                ],
              ),
            ),
            Balls(
              ballsFor(won: r.won, performance: r.performance),
              size: 11,
              empty: c.muted,
            ),
            SizedBox(
              width: 76,
              child: Padding(
                padding: const EdgeInsets.only(left: 10),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerRight,
                  child: Text(
                    formatNumber(r.score),
                    style: ArenaType.score(24),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class SubpageHeader extends StatelessWidget {
  const SubpageHeader(this.title, {super.key});
  final String title;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(8, 8, 20, 12),
    child: Row(
      children: [
        RoundIconButton(
          Icons.arrow_back_rounded,
          label: 'Back',
          onTap: () => context.canPop() ? context.pop() : context.go('/'),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Semantics(
            header: true,
            child: Text(title, style: ArenaType.title),
          ),
        ),
      ],
    ),
  );
}
