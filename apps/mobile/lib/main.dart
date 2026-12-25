import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'core/alerts.dart';
import 'core/preferences.dart';
import 'core/push.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final (push, saved, alerts) = await (
    initPush(),
    loadPreferences(),
    loadAlerts(),
  ).wait;
  runApp(
    ProviderScope(
      overrides: [
        pushAvailableProvider.overrideWithValue(push),
        savedPreferencesProvider.overrideWithValue(saved),
        savedAlertsProvider.overrideWithValue(alerts),
      ],
      child: const PrismGoApp(),
    ),
  );
}

class PrismGoApp extends ConsumerWidget {
  const PrismGoApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return MaterialApp.router(
      title: 'PrismGo',
      theme: appTheme,
      darkTheme: appDarkTheme,
      themeAnimationDuration: const Duration(milliseconds: 500),
      themeAnimationCurve: Curves.easeInOut,
      themeMode: ref.watch(preferencesProvider).theme,
      routerConfig: ref.watch(routerProvider),
      debugShowCheckedModeBanner: false,
    );
  }
}
