import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../core/theme.dart';
import '../core/widgets.dart';

class HomeShell extends StatelessWidget {
  const HomeShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _tabs = [
    (Icons.today_rounded, 'Today'),
    (Icons.grid_view_rounded, 'Courts'),
    (Icons.person_rounded, 'You'),
  ];

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    Widget tab(int i) {
      final (icon, text) = _tabs[i];
      return Pressable(
        selected: i == shell.currentIndex,
        onTap: () =>
            shell.goBranch(i, initialLocation: i == shell.currentIndex),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: i == shell.currentIndex ? c.ink : c.muted),
              const SizedBox(height: 3),
              Text(
                text,
                style: ArenaType.small.copyWith(
                  fontVariations: [
                    FontVariation('wght', i == shell.currentIndex ? 720 : 500),
                  ],
                  color: i == shell.currentIndex ? c.ink : c.muted,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // On a tablet the sides are free and height is dear.
    if (isWide(context)) {
      return Scaffold(
        body: SafeArea(
          right: false,
          bottom: false,
          child: Row(
            children: [
              Container(
                width: 104,
                decoration: BoxDecoration(
                  border: Border(right: BorderSide(color: c.line)),
                ),
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: 1.4,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < _tabs.length; i++)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 8),
                          child: tab(i),
                        ),
                    ],
                  ),
                ),
              ),
              Expanded(child: shell),
            ],
          ),
        ),
      );
    }
    return Scaffold(
      body: shell,
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          color: c.ground,
          border: Border(top: BorderSide(color: c.line)),
        ),
        child: SafeArea(
          top: false,
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.4,
                child: Row(
                  children: [
                    for (var i = 0; i < _tabs.length; i++)
                      Expanded(child: tab(i)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
