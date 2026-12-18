import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Overridden in `main` once loaded, so settings are ready on the first frame.
final preferencesProvider = Provider<SharedPreferencesWithCache>(
  (_) => throw StateError('preferencesProvider must be overridden'),
);

class Settings {
  const Settings({
    required this.name,
    required this.sound,
    required this.haptics,
    required this.theme,
    required this.onboarded,
  });

  final String name;
  final bool sound;
  final bool haptics;
  final ThemeMode theme;
  final bool onboarded;

  Settings copyWith({
    String? name,
    bool? sound,
    bool? haptics,
    ThemeMode? theme,
    bool? onboarded,
  }) => Settings(
    name: name ?? this.name,
    sound: sound ?? this.sound,
    haptics: haptics ?? this.haptics,
    theme: theme ?? this.theme,
    onboarded: onboarded ?? this.onboarded,
  );
}

final settingsProvider = NotifierProvider<SettingsNotifier, Settings>(
  SettingsNotifier.new,
);

class SettingsNotifier extends Notifier<Settings> {
  static const keys = {'name', 'sound', 'haptics', 'theme', 'onboarded'};

  SharedPreferencesWithCache get _prefs => ref.read(preferencesProvider);

  @override
  Settings build() {
    final p = ref.watch(preferencesProvider);
    return Settings(
      name: p.getString('name') ?? '',
      sound: p.getBool('sound') ?? true,
      haptics: p.getBool('haptics') ?? true,
      theme:
          ThemeMode.values.asNameMap()[p.getString('theme')] ??
          ThemeMode.system,
      onboarded: p.getBool('onboarded') ?? false,
    );
  }

  void setName(String v) {
    state = state.copyWith(name: v.trim());
    _prefs.setString('name', v.trim()).ignore();
  }

  void setSound(bool v) {
    state = state.copyWith(sound: v);
    _prefs.setBool('sound', v).ignore();
  }

  void setHaptics(bool v) {
    state = state.copyWith(haptics: v);
    _prefs.setBool('haptics', v).ignore();
  }

  void setTheme(ThemeMode v) {
    state = state.copyWith(theme: v);
    _prefs.setString('theme', v.name).ignore();
  }

  void finishOnboarding() {
    state = state.copyWith(onboarded: true);
    _prefs.setBool('onboarded', true).ignore();
  }
}
