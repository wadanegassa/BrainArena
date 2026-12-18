import 'package:flutter/material.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';

/// Digits laid out like a phone's.
class Keypad extends StatelessWidget {
  const Keypad({
    super.key,
    required this.onDigit,
    required this.onBack,
    this.onSkip,
  });

  final ValueChanged<int> onDigit;
  final VoidCallback onBack;

  /// Leaves its place empty when there is nothing to skip.
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    Widget key(
      Widget child,
      VoidCallback onTap, {
      String? label,
      bool soft = false,
    }) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(4),
        child: Pressable(
          onTap: onTap,
          label: label,
          scale: 0.94,
          child: Container(
            height: 58,
            alignment: Alignment.center,
            decoration: ShapeDecoration(
              color: soft ? null : c.surface,
              shape: const StadiumBorder(),
            ),
            child: child,
          ),
        ),
      ),
    );
    Widget digit(int d) =>
        key(Text('$d', style: ArenaType.digit(28)), () => onDigit(d));

    return Column(
      children: [
        for (final row in const [
          [1, 2, 3],
          [4, 5, 6],
          [7, 8, 9],
        ])
          Row(children: [for (final d in row) digit(d)]),
        Row(
          children: [
            if (onSkip case final skip?)
              key(Text('Skip', style: ArenaType.button), skip, soft: true)
            else
              const Spacer(),
            digit(0),
            key(
              Icon(Icons.backspace_outlined, color: c.ink),
              onBack,
              label: 'Delete',
              soft: true,
            ),
          ],
        ),
      ],
    );
  }
}
