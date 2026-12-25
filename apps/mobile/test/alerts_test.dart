import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prismgo/core/alerts.dart';
import 'package:prismgo/main.dart';
import 'package:prismgo_api/prismgo_api.dart';

import 'fakes.dart';

/// A phone we can switch alerts on and off on.
class FakeDevice extends AlertsDevice {
  FakeDevice({this.allowed = true, this.extraSwitches = false});

  bool allowed;
  final bool extraSwitches;
  bool allowWhenAsked = true;
  final calls = <String>[];

  @override
  Future<AlertsStatus?> status() async =>
      AlertsStatus(allowed: allowed, extraSwitches: extraSwitches);

  @override
  Future<void> ask() async {
    calls.add('ask');
    allowed = allowWhenAsked;
  }

  @override
  Future<void> openSettings() async => calls.add('settings');

  @override
  Future<void> sendTest() async => calls.add('test');
}

Future<void> open(
  WidgetTester tester,
  FakeDevice device, {
  MeDto? user,
  AlertsChoice? choice,
}) async {
  // The narrowest phone we support, with enlarged text.
  tester.view.physicalSize = const Size(360 * 3, 640 * 3);
  tester.view.devicePixelRatio = 3;
  tester.platformDispatcher.textScaleFactorTestValue = 1.5;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...offline(session: FakeSession(user ?? me())),
        alertsDeviceProvider.overrideWithValue(device),
        savedAlertsProvider.overrideWithValue(
          Alerts(status: await device.status(), choice: choice),
        ),
      ],
      child: const PrismGoApp(),
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> tap(WidgetTester tester, String text) async {
  await tester.ensureVisible(find.text(text));
  await tester.pumpAndSettle();
  await tester.tap(find.text(text));
  await tester.pumpAndSettle();
  expect(tester.takeException(), isNull);
}

final bar = find.textContaining('Alerts are not set up');

void main() {
  setUp(() => FlutterSecureStorage.setMockInitialValues({}));

  testWidgets('everyone sets up alerts once, before Today', (tester) async {
    final device = FakeDevice(allowed: false);
    await open(tester, device);
    expect(find.text('Hello, Rahul'), findsNothing);
    expect(
      find.textContaining('the moment your trip is approved'),
      findsOneWidget,
    );
    expect(find.text('Do this later'), findsNothing);

    await tap(tester, 'Allow alerts');
    expect(device.calls, ['ask']);
    await tap(tester, 'Send a test alert');
    expect(device.calls, ['ask', 'test']);
    await tap(tester, 'Yes, I saw it');

    expect(find.text('Hello, Rahul'), findsOneWidget);
    expect(bar, findsNothing);
    expect((await loadAlerts(device)).choice, AlertsChoice.confirmed);
  });

  testWidgets('phones with extra switches get the settings first', (
    tester,
  ) async {
    final device = FakeDevice(extraSwitches: true);
    await open(tester, device, user: me(roles: const [Role.hod]));
    expect(
      find.textContaining('the moment someone needs a vehicle'),
      findsOneWidget,
    );
    expect(find.textContaining('Floating notifications'), findsOneWidget);

    await tap(tester, 'Open settings');
    expect(device.calls, ['settings']);
    await tap(tester, 'Send a test alert');
    await tap(tester, "No, I didn't");
    // After trying, nobody is locked out, but Today keeps saying so.
    await tap(tester, 'Do this later');
    expect(find.text('Hello, Rahul'), findsOneWidget);
    expect(bar, findsOneWidget);

    await tester.tap(bar);
    await tester.pumpAndSettle();
    await tap(tester, 'Open settings');
    await tap(tester, 'Send a test alert');
    await tap(tester, 'Yes, I saw it');
    expect(find.text('Hello, Rahul'), findsOneWidget);
    expect(bar, findsNothing);
  });

  testWidgets('refusing still lets people in, with the bar', (tester) async {
    final device = FakeDevice(allowed: false)..allowWhenAsked = false;
    await open(tester, device);
    await tap(tester, 'Allow alerts');
    expect(find.text('Send a test alert'), findsNothing);
    await tap(tester, 'Do this later');
    expect(find.text('Hello, Rahul'), findsOneWidget);
    expect(bar, findsOneWidget);
  });

  testWidgets('done once is done, until alerts are blocked again', (
    tester,
  ) async {
    final device = FakeDevice();
    await open(tester, device, choice: AlertsChoice.confirmed);
    expect(find.text('Hello, Rahul'), findsOneWidget);
    expect(bar, findsNothing);

    // Blocked in the phone's settings while the app was away.
    device.allowed = false;
    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
    expect(bar, findsOneWidget);
  });

  testWidgets('phones that can\'t be asked go straight to Today', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: offline(session: FakeSession(me())),
        child: const PrismGoApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Hello, Rahul'), findsOneWidget);
    expect(bar, findsNothing);
  });
}
