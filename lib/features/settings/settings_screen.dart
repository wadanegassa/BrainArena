import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme.dart';
import '../../core/widgets.dart';
import '../../data/providers.dart';
import '../../data/settings.dart';
import '../profile/history_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = context.arena;
    final settings = ref.watch(settingsProvider);
    final notifier = ref.read(settingsProvider.notifier);

    Widget toggle(
      String title,
      String detail,
      bool value,
      ValueChanged<bool> onChanged,
    ) => MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: ArenaType.heading),
                  Text(detail, style: ArenaType.small.copyWith(color: c.muted)),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Switch(
              value: value,
              onChanged: onChanged,
              activeThumbColor: c.ground,
              activeTrackColor: c.ink,
              inactiveThumbColor: c.muted,
              inactiveTrackColor: c.raised,
              trackOutlineColor: const WidgetStatePropertyAll(
                Colors.transparent,
              ),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              children: [
                const SubpageHeader('Settings'),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 40),
                    children: [
                      NameField(
                        initial: settings.name,
                        onChanged: notifier.setName,
                      ),
                      const SizedBox(height: 26),
                      Text('Appearance', style: ArenaType.heading),
                      const SizedBox(height: 10),
                      Segments(
                        options: const {
                          ThemeMode.system: 'Match device',
                          ThemeMode.light: 'Light',
                          ThemeMode.dark: 'Dark',
                        },
                        value: settings.theme,
                        onChanged: notifier.setTheme,
                      ),
                      const SizedBox(height: 18),
                      toggle(
                        'Sound',
                        'Plays alongside your own music',
                        settings.sound,
                        (v) {
                          notifier.setSound(v);
                          if (v) ref.read(gameFeelProvider).right();
                        },
                      ),
                      toggle(
                        'Vibration',
                        'A light touch on taps and results',
                        settings.haptics,
                        (v) {
                          notifier.setHaptics(v);
                          if (v) ref.read(gameFeelProvider).tap();
                        },
                      ),
                      const SizedBox(height: 26),
                      Text('Your data', style: ArenaType.heading),
                      const SizedBox(height: 4),
                      Text(
                        'Your progress is stored on this device. BrainArena '
                        'has no account and no servers. If your phone backs '
                        'up its apps, that backup may include it.',
                        style: ArenaType.body.copyWith(color: c.muted),
                      ),
                      const SizedBox(height: 16),
                      ArenaButton(
                        'Erase all progress',
                        quiet: true,
                        ink: c.danger,
                        onTap: () => _confirmErase(context, ref),
                      ),
                      const SizedBox(height: 26),
                      ArenaButton(
                        'Open source licences',
                        quiet: true,
                        onTap: () => showLicensePage(
                          context: context,
                          applicationName: 'BrainArena',
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmErase(BuildContext context, WidgetRef ref) async {
    final c = context.arena;
    final repository = ref.read(repositoryProvider);
    final messenger = ScaffoldMessenger.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: c.surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 380),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Erase all progress?', style: ArenaType.title),
                const SizedBox(height: 10),
                Text(
                  'Your level, streak, records, achievements and unfinished '
                  "games will be deleted. This can't be undone.",
                  style: ArenaType.body.copyWith(color: c.muted),
                ),
                const SizedBox(height: 24),
                ArenaButton(
                  'Erase all progress',
                  fill: c.danger,
                  ink: c.surface,
                  onTap: () => Navigator.pop(context, true),
                ),
                const SizedBox(height: 10),
                ArenaButton(
                  'Keep it',
                  quiet: true,
                  onTap: () => Navigator.pop(context, false),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (sure != true) return;
    String message;
    try {
      await repository.eraseEverything();
      message = 'All progress erased';
    } on Object catch (e) {
      debugPrint('Erasing failed: $e');
      message = "Your progress couldn't be erased. Try again.";
    }
    messenger.showSnackBar(SnackBar(content: Text(message)));
  }
}

class NameField extends StatefulWidget {
  const NameField({super.key, required this.initial, required this.onChanged});
  final String initial;
  final ValueChanged<String> onChanged;

  @override
  State<NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<NameField> {
  late final _controller = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.arena;
    OutlineInputBorder border(Color color, double width) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(6),
      borderSide: BorderSide(color: color, width: width),
    );
    return TextField(
      controller: _controller,
      onChanged: widget.onChanged,
      maxLength: 20,
      textCapitalization: TextCapitalization.words,
      textInputAction: TextInputAction.done,
      style: ArenaType.heading,
      cursorColor: c.ink,
      decoration: InputDecoration(
        labelText: 'Name (optional)',
        labelStyle: ArenaType.body.copyWith(color: c.muted),
        floatingLabelStyle: ArenaType.small.copyWith(color: c.muted),
        counterText: '',
        filled: true,
        fillColor: c.surface,
        enabledBorder: border(c.line, 1.5),
        focusedBorder: border(c.ink, 2),
      ),
    );
  }
}
