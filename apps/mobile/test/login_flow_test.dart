import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prismgo/app/router.dart';
import 'package:prismgo/features/home/home_screen.dart';
import 'package:prismgo/features/requests/request_form_screen.dart';
import 'package:prismgo/main.dart';
import 'package:prismgo_api/prismgo_api.dart';

import 'fakes.dart';

Future<FakeSession> pumpApp(WidgetTester tester, {MeDto? signedIn}) async {
  final session = FakeSession(signedIn);
  await tester.pumpWidget(
    ProviderScope(
      overrides: offline(session: session),
      child: const PrismGoApp(),
    ),
  );
  await tester.pumpAndSettle();
  return session;
}

void main() {
  testWidgets('logged-out users land on login and can sign in', (tester) async {
    final session = await pumpApp(tester);
    expect(find.text('Log in'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('phone')), '90000 00005');
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();

    expect(session.requestedPhone, '+919000000005');
    expect(find.text('Test code: 424242'), findsOneWidget);

    await tester.enterText(find.byKey(const Key('code')), '424242');
    await tester.pumpAndSettle();

    expect(session.verifiedCode, '424242');
    expect(find.text('Hello, Rahul'), findsOneWidget);
    expect(find.text('Request a vehicle'), findsOneWidget);
    expect(find.text('Approvals'), findsNothing);
  });

  testWidgets('only requesters can open the request form', (tester) async {
    Future<Finder> open(Role role, [Role? also]) async {
      await tester.pumpWidget(const SizedBox());
      await pumpApp(tester, signedIn: me(roles: [role, ?also]));
      ProviderScope.containerOf(
        tester.element(find.byType(HomeScreen)),
      ).read(routerProvider).go('/requests/new');
      await tester.pumpAndSettle();
      return find.byType(RequestFormScreen);
    }

    expect(await open(Role.superAdmin), findsNothing);
    expect(await open(Role.transportManager), findsNothing);
    expect(await open(Role.requester), findsOneWidget);
    expect(await open(Role.hod), findsNothing);
    expect(await open(Role.hod, Role.requester), findsNothing);
  });

  testWidgets('the keyboard Send and Done keys submit number and code', (
    tester,
  ) async {
    final session = await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('phone')), '9000000005');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(session.requestedPhone, '+919000000005');

    await tester.enterText(find.byKey(const Key('code')), '4242');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(find.text('Enter the 6-digit code'), findsOneWidget);
    expect(session.verifiedCode, isNull);

    // The 6th digit verifies; Done right after must not verify a second time.
    await tester.enterText(find.byKey(const Key('code')), '424242');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(session.verifiedCode, '424242');
    expect(session.verifyCalls, 1);
    expect(find.text('Hello, Rahul'), findsOneWidget);
  });

  testWidgets('rejects an invalid number locally', (tester) async {
    final session = await pumpApp(tester);
    await tester.enterText(find.byKey(const Key('phone')), '12345');
    await tester.tap(find.text('Send code'));
    await tester.pumpAndSettle();

    expect(find.text('Enter a valid 10-digit mobile number'), findsOneWidget);
    expect(session.requestedPhone, isNull);
  });

  testWidgets('a restored session opens home; logout returns to login', (
    tester,
  ) async {
    await pumpApp(tester, signedIn: me());
    expect(find.text('Hello, Rahul'), findsOneWidget);
    // Server status stays out of the way while everything works.
    expect(find.textContaining('PrismGo is having trouble'), findsNothing);

    await tester.tap(find.byTooltip('Account'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();
    expect(find.text('Log in'), findsOneWidget);
  });

  testWidgets('HODs get an Approvals tab; requesters do not', (tester) async {
    await pumpApp(
      tester,
      signedIn: me(roles: const [Role.hod, Role.requester], name: 'Hema'),
    );
    expect(
      find.widgetWithText(NavigationDestination, 'Approvals'),
      findsOneWidget,
    );
    // HODs only approve, even when they also hold the requester role.
    expect(
      find.widgetWithText(NavigationDestination, 'My trips'),
      findsNothing,
    );
    expect(find.text('Request a vehicle'), findsNothing);
    expect(find.text('Waiting for your approval'), findsOneWidget);
  });

  testWidgets('a request sent while the app was away shows on return', (
    tester,
  ) async {
    final pending = <RequestDto>[];
    await tester.pumpWidget(
      ProviderScope(
        overrides: offline(
          session: FakeSession(me(roles: const [Role.hod], name: 'Hema')),
          pending: pending,
        ),
        child: const PrismGoApp(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining("You're all caught up"), findsOneWidget);

    for (final s in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    pending.add(request(actions: const ['approve', 'reject']));
    for (final s in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      tester.binding.handleAppLifecycleStateChanged(s);
    }
    await tester.pumpAndSettle();
    expect(find.textContaining("You're all caught up"), findsNothing);
    expect(find.text('Client visit'), findsOneWidget);
  });

  testWidgets('transport managers can dispatch from the phone', (tester) async {
    await pumpApp(
      tester,
      signedIn: me(roles: const [Role.transportManager], name: 'Tarun'),
    );
    expect(
      find.widgetWithText(NavigationDestination, 'Dispatch'),
      findsOneWidget,
    );
    expect(find.widgetWithText(NavigationDestination, 'Map'), findsOneWidget);
    // They don't request vehicles themselves.
    expect(find.text('Request a vehicle'), findsNothing);
  });

  testWidgets('a brand-new number is asked for their name first', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: offline(session: FakeSession(me(name: ''))),
        child: const PrismGoApp(),
      ),
    );
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Welcome to PrismGo'), findsOneWidget);
    expect(find.text('Hello, Rahul'), findsNothing);

    await tester.tap(find.byKey(const Key('profile-save')));
    await tester.pump(const Duration(milliseconds: 100));
    expect(find.text('Enter your full name'), findsOneWidget);
  });
}
