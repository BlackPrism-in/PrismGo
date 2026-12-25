import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prismgo/app/theme.dart';
import 'package:prismgo/features/approvals/approvals_screen.dart';
import 'package:prismgo/features/dispatch/assign_screen.dart';
import 'package:prismgo/features/notifications/notifications_screen.dart';
import 'package:prismgo/features/requests/request_detail_screen.dart';
import 'package:prismgo/features/requests/place_field.dart';
import 'package:prismgo/features/requests/request_form_screen.dart';
import 'package:prismgo/shared/motion.dart';
import 'package:prismgo_api/prismgo_api.dart';

import 'fakes.dart';

void _ignore(Page<Object?> _) {}

Future<void> pump(
  WidgetTester tester,
  Widget screen,
  List<Override> overrides,
) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: overrides,
      child: MaterialApp(theme: appTheme, home: screen),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('HOD approves from the list', (tester) async {
    late FakeActions fake;
    await pump(
      tester,
      const ApprovalsScreen(),
      offline(
        session: FakeSession(me(roles: const [Role.hod])),
        pending: [
          request(actions: const ['approve', 'reject', 'cancel']),
        ],
        actions: (ref) => fake = FakeActions(ref),
      ),
    );

    expect(find.text('Waiting for you (1)'), findsOneWidget);
    await tester.tap(find.text('Approve'));
    await tester.pumpAndSettle();

    // One tap, no dialog.
    expect(fake.calls, ['approve:r1:']);
    expect(find.text("Approved Rahul Requester's trip"), findsOneWidget);
  });

  testWidgets('sliding approves only when it reaches the end', (tester) async {
    FakeActions? fake;
    await pump(
      tester,
      const ApprovalsScreen(),
      offline(
        session: FakeSession(me(roles: const [Role.hod])),
        pending: [
          request(actions: const ['approve', 'reject', 'cancel']),
        ],
        actions: (ref) => fake = FakeActions(ref),
      ),
    );
    final slide = find.byType(SlideToConfirm);
    final from = tester.getTopLeft(slide) + const Offset(20, 26);
    final room = tester.getSize(slide).width;
    await tester.dragFrom(from, Offset(room * 0.4, 0));
    await tester.pumpAndSettle();
    expect(fake?.calls ?? const [], isEmpty);
    await tester.dragFrom(from, Offset(room, 0));
    await tester.pumpAndSettle();
    expect(fake!.calls, ['approve:r1:']);
  });

  testWidgets('sliders follow the finger and never go into the past', (
    tester,
  ) async {
    var time = const TimeOfDay(hour: 12, minute: 0);
    var people = 1;
    await tester.pumpWidget(
      MaterialApp(
        theme: appTheme,
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, set) => Column(
              children: [
                TimeSlider(
                  value: time,
                  earliest: const TimeOfDay(hour: 9, minute: 5),
                  onChanged: (v) => set(() => time = v),
                ),
                PeopleSlider(
                  value: people,
                  onChanged: (v) => set(() => people = v),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    final box = tester.getRect(find.byType(TimeSlider));
    await tester.dragFrom(
      Offset(box.center.dx, box.top + 24),
      Offset(-box.width, 0),
    );
    await tester.pumpAndSettle();
    expect(time, const TimeOfDay(hour: 9, minute: 15));

    final seats = tester.getRect(find.byType(PeopleSlider));
    await tester.tapAt(Offset(seats.right - 24, seats.center.dy));
    await tester.pumpAndSettle();
    expect(people, 12);
    expect(
      tester.getSemantics(find.bySemanticsLabel('People travelling')),
      matchesSemantics(
        label: 'People travelling',
        value: '12',
        increasedValue: '12',
        decreasedValue: '11',
        isSlider: true,
        hasDecreaseAction: true,
      ),
    );
  });

  testWidgets('HOD approves with a note from the trip', (tester) async {
    tester.view.physicalSize = const Size(1200, 4200);
    addTearDown(tester.view.reset);
    late FakeActions fake;
    await pump(
      tester,
      const RequestDetailScreen(id: 'r1'),
      offline(
        session: FakeSession(me(roles: const [Role.hod])),
        byId: {
          'r1': request(actions: const ['approve', 'reject']),
        },
        actions: (ref) => fake = FakeActions(ref),
      ),
    );
    await tester.tap(find.text('Approve with a note'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('decision-text')), 'Go ahead');
    await tester.tap(find.widgetWithText(FilledButton, 'Approve').last);
    await tester.pumpAndSettle();
    expect(fake.calls, ['approve:r1:Go ahead']);
  });

  group('assigning', () {
    final conflict = ConflictDto(
      requestCode: 'PG-0999',
      requestId: 'other',
      from: DateTime.now(),
      to: DateTime.now(),
    );
    final availability = AvailabilityDto(
      vehicles: [
        AvailableVehicleDto(
          id: 'busy',
          regNo: 'WB73A0001',
          type: 'Sedan',
          seats: 4,
          available: false,
          fits: true,
          conflict: conflict,
        ),
        AvailableVehicleDto(
          id: 'free',
          regNo: 'WB74B0002',
          type: 'SUV',
          seats: 7,
          available: true,
          fits: true,
        ),
      ],
      drivers: [
        AvailableDriverDto(
          id: 'd1',
          name: 'Bikash Roy',
          phone: '+919000000103',
          available: true,
        ),
        AvailableDriverDto(
          id: 'd2',
          name: 'Dipak Sarkar',
          phone: '+919000000104',
          available: true,
          defaultVehicleId: 'free',
        ),
      ],
    );

    testWidgets('busy vehicles are locked; the usual driver is filled in', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 3600);
      addTearDown(tester.view.reset);
      late FakeActions fake;
      await pump(
        tester,
        const Navigator(
          onDidRemovePage: _ignore,
          pages: [
            MaterialPage(child: SizedBox()),
            MaterialPage(child: AssignScreen(id: 'r1')),
          ],
        ),
        offline(
          session: FakeSession(me(roles: const [Role.transportManager])),
          byId: {
            'r1': request(
              status: RequestStatus.approved,
              actions: const ['assign'],
            ),
          },
          availability: availability,
          actions: (ref) => fake = FakeActions(ref),
        ),
      );

      // The button says what is still missing.
      FilledButton book([String label = 'Book this vehicle']) =>
          tester.widget<FilledButton>(find.widgetWithText(FilledButton, label));
      expect(find.text('On PG-0999'), findsOneWidget);
      await tester.tap(find.text('WB 73 A 0001'));
      await tester.pump();
      expect(book('Choose a vehicle').onPressed, isNull);

      await tester.tap(find.text('WB 74 B 0002'));
      await tester.pump();
      expect(find.text('Usually drives this'), findsOneWidget);
      book().onPressed!();
      await tester.pump();
      expect(fake.calls, ['assign:r1:free:d2']);
    });
  });

  testWidgets('declining needs a reason', (tester) async {
    late FakeActions fake;
    await pump(
      tester,
      const ApprovalsScreen(),
      offline(
        session: FakeSession(me(roles: const [Role.hod])),
        pending: [
          request(actions: const ['approve', 'reject']),
        ],
        actions: (ref) => fake = FakeActions(ref),
      ),
    );

    await tester.tap(find.widgetWithText(TextButton, 'Decline'));
    await tester.pumpAndSettle();
    final decline = find.widgetWithText(FilledButton, 'Decline');
    expect(tester.widget<FilledButton>(decline).onPressed, isNull);

    await tester.enterText(
      find.byKey(const Key('decision-text')),
      'Use the shuttle',
    );
    await tester.pump();
    await tester.tap(decline);
    await tester.pumpAndSettle();
    expect(fake.calls, ['reject:r1:Use the shuttle']);
  });

  testWidgets('detail shows only allowed actions and the driver card', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 4200);
    addTearDown(tester.view.reset);
    final assigned = request(
      status: RequestStatus.assigned,
      actions: const ['cancel'],
      trip: trip(),
    );
    await pump(
      tester,
      const RequestDetailScreen(id: 'r1'),
      offline(session: FakeSession(me()), byId: {'r1': assigned}),
    );

    expect(
      find.bySemanticsLabel(RegExp('Progress: Vehicle booked')),
      findsOneWidget,
    );
    // Spaced the way it is painted on the plate.
    expect(find.text('KA 01 AB 1001'), findsOneWidget);
    expect(find.text('Suresh Kumar'), findsOneWidget);
    expect(find.widgetWithText(OutlinedButton, 'Call'), findsOneWidget);
    expect(find.text('Cancel trip'), findsOneWidget);
    expect(find.text('Approve'), findsNothing);
    expect(find.text('Edit'), findsNothing);
  });

  testWidgets('a finger on the trip map scrolls the page', (tester) async {
    await pump(
      tester,
      const RequestDetailScreen(id: 'r1'),
      offline(
        session: FakeSession(me()),
        byId: {'r1': request(status: RequestStatus.assigned, trip: trip())},
      ),
    );
    final map = find.byType(FlutterMap);
    final before = tester.getTopLeft(map).dy;
    await tester.drag(map, const Offset(0, -120), warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(tester.getTopLeft(map).dy, lessThan(before - 80));
  });

  testWidgets(
    'addresses must be picked from search results; no coordinates box',
    (tester) async {
      final searched = <String>[];
      await pump(tester, const RequestFormScreen(), [
        ...offline(session: FakeSession(me())),
        placeSearchProvider.overrideWithValue((q) async {
          searched.add(q);
          return q.toLowerCase().contains('nowhere')
              ? <LocationDto>[]
              : [
                  LocationDto(
                    address: 'Hill Cart Road, Siliguri, West Bengal',
                    lat: 26.7191,
                    lng: 88.4204,
                  ),
                ];
        }),
      ]);

      FilledButton submit() => tester.widget<FilledButton>(
        find.widgetWithText(FilledButton, 'Send request', skipOffstage: false),
      );
      expect(find.textContaining('coordinates'), findsNothing);
      expect(submit().onPressed, isNull);

      // Typed text alone is not an address.
      await tester.enterText(
        find.byKey(const Key('place-Pickup')),
        'Hill Cart',
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(searched, ['Hill Cart']);
      expect(find.text('Choose an address from the list'), findsOneWidget);

      await tester.tap(find.text('Hill Cart Road'));
      await tester.pump();
      expect(find.text('Choose an address from the list'), findsNothing);
      expect(find.byIcon(Icons.check_circle), findsOneWidget);

      await tester.enterText(
        find.byKey(const Key('place-Drop')),
        'Nowhere land',
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.pump();
      expect(
        find.text('No matching place. Try an area, road or landmark nearby.'),
        findsOneWidget,
      );
      expect(submit().onPressed, isNull);
    },
  );

  testWidgets('alerts list shows unread state', (tester) async {
    await pump(
      tester,
      const NotificationsScreen(),
      offline(
        session: FakeSession(me()),
        notifications: [
          NotificationDto(
            id: 'n1',
            template: 'request_approved',
            title: 'PG-1001 approved',
            body: 'Hema approved the trip.',
            requestId: 'r1',
            createdAt: DateTime.now().subtract(const Duration(minutes: 5)),
          ),
        ],
      ),
    );

    expect(find.text('PG-1001 approved'), findsOneWidget);
    expect(find.text('Mark all read'), findsOneWidget);
    expect(find.byIcon(Icons.circle), findsOneWidget);
  });
}
