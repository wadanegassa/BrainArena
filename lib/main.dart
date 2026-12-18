import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app.dart';
import 'data/settings.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(
      ['Archivo'],
      'Copyright 2020 The Archivo Project Authors '
      '(https://github.com/Omnibus-Type/Archivo)\n\n'
      'Licensed under the SIL Open Font License, Version 1.1. '
      'The licence is available at https://openfontlicense.org',
    );
  });
  final preferences = await SharedPreferencesWithCache.create(
    cacheOptions: const SharedPreferencesWithCacheOptions(
      allowList: SettingsNotifier.keys,
    ),
  );
  runApp(
    ProviderScope(
      overrides: [preferencesProvider.overrideWithValue(preferences)],
      child: const BrainArenaApp(),
    ),
  );
}
