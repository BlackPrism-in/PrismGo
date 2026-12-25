import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prismgo/app/theme.dart';
import 'package:prismgo/features/approvals/approvals_screen.dart';
import 'package:prismgo/features/dispatch/assign_screen.dart';
import 'package:prismgo/features/dispatch/dispatch_screen.dart';
import 'package:prismgo/features/home/home_screen.dart';
import 'package:prismgo/features/requests/request_detail_screen.dart';
import 'package:prismgo/features/requests/request_form_screen.dart';
import 'package:prismgo/features/requests/requests_screen.dart';
import 'package:prismgo_api/prismgo_api.dart';

import 'fakes.dart';

/// Every main screen on a narrow phone, in light and dark, with normal and
/// enlarged text. A widget running off the side fails the test.
void main() {
  final booked = request(
    id: 'r2',
    status: RequestStatus.assigned,
    actions: const ['cancel', 'reassign', 'start'],
    trip: trip(),
  );
  final waiting = request(actions: const ['approve', 'reject', 'cancel']);
  final all = me(
    roles: const [Role.requester, Role.hod, Role.transportManager],
  );
  final availability = AvailabilityDto(
    vehicles: [
      AvailableVehicleDto(
        id: 'v',
        regNo: 'WB74AC2201',
        type: 'Tempo Traveller',
        seats: 12,
        available: true,
        fits: true,
      ),
    ],
    drivers: [
      AvailableDriverDto(
        id: 'd',
        name: 'Venkatanarasimharajuvaripeta Raman',
        phone: '+919000000101',
        available: true,
      ),
    ],
  );
  final screens = <String, Widget>{
    'today': HomeScreen(me: all),
    'my trips': const RequestsScreen(),
    'approvals': const ApprovalsScreen(),
    'dispatch': const DispatchScreen(),
    'assign': const AssignScreen(id: 'r1'),
    'detail': const RequestDetailScreen(id: 'r2'),
    'form': const RequestFormScreen(againId: 'r2'),
  };

  for (final MapEntry(key: name, value: screen) in screens.entries) {
    for (final scale in [1.0, 1.5]) {
      for (final theme in [appTheme, appDarkTheme]) {
        testWidgets('$name fits at ${scale}x, ${theme.brightness.name}', (
          tester,
        ) async {
          tester.view.physicalSize = const Size(360 * 3, 3000 * 3);
          tester.view.devicePixelRatio = 3;
          addTearDown(tester.view.reset);
          await tester.pumpWidget(
            ProviderScope(
              overrides: offline(
                session: FakeSession(all),
                mine: [booked, waiting],
                pending: [waiting],
                byId: {'r1': waiting, 'r2': booked},
                availability: availability,
              ),
              child: MaterialApp(
                theme: theme,
                builder: (context, child) => MediaQuery(
                  data: MediaQuery.of(
                    context,
                  ).copyWith(textScaler: TextScaler.linear(scale)),
                  child: child!,
                ),
                home: screen,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(tester.takeException(), isNull);
        });
      }
    }
  }
}
