import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prismgo/app/theme.dart';
import 'package:prismgo/core/preferences.dart';
import 'package:prismgo/features/home/home_screen.dart';

import 'fakes.dart';

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  test('the map follows the app until someone chooses', () {
    expect(const Preferences().mapIsDark(Brightness.dark), isTrue);
    expect(const Preferences().mapIsDark(Brightness.light), isFalse);
    expect(
      const Preferences(map: MapLook.light).mapIsDark(Brightness.dark),
      isFalse,
    );
    expect(
      const Preferences(map: MapLook.dark).mapIsDark(Brightness.light),
      isTrue,
    );
  });

  testWidgets('choosing in the account sheet applies at once and is kept', (
    tester,
  ) async {
    // The narrowest phone we support, with enlarged text.
    tester.view.physicalSize = const Size(360 * 3, 640 * 3);
    tester.view.devicePixelRatio = 3;
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearAllTestValues);
    final user = me();
    await tester.pumpWidget(
      ProviderScope(
        overrides: offline(session: FakeSession(user)),
        child: Consumer(
          builder: (context, ref, _) => MaterialApp(
            theme: appTheme,
            darkTheme: appDarkTheme,
            themeMode: ref.watch(preferencesProvider).theme,
            home: HomeScreen(me: user),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    Brightness look() =>
        Theme.of(tester.element(find.byType(HomeScreen))).brightness;
    expect(look(), Brightness.light);

    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Dark').first);
    await tester.tap(find.text('Dark').first);
    await tester.pumpAndSettle();
    expect(look(), Brightness.dark);

    await tester.ensureVisible(find.text('Light').last);
    await tester.tap(find.text('Light').last);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    final saved = await loadPreferences();
    expect(saved.theme, ThemeMode.dark);
    expect(saved.map, MapLook.light);
  });
}
