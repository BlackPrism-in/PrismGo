import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prismgo/app/theme.dart';
import 'package:prismgo/core/api.dart';
import 'package:prismgo/features/requests/requests_providers.dart';
import 'package:prismgo/features/tracking/trip_track.dart';
import 'package:prismgo/shared/trip.dart';
import 'package:prismgo_api/prismgo_api.dart';

import 'fakes.dart';

void main() {
  final now = DateTime(2026, 12, 25, 12);

  test('trips are split into next, lapsed and past', () {
    RequestDto at(String id, int hours, RequestStatus s) => request(
      id: id,
      status: s,
      startAt: now.add(Duration(hours: hours)),
    );
    final sorted = sortTrips([
      at('later', 30, RequestStatus.approved),
      at('soon', 2, RequestStatus.assigned),
      at('missed', -5, RequestStatus.pendingApproval),
      at('driving', -5, RequestStatus.inProgress),
      at('done', -50, RequestStatus.completed),
    ], now: now);
    expect(sorted.upcoming.map((r) => r.id), ['driving', 'soon', 'later']);
    expect(sorted.lapsed.map((r) => r.id), ['missed']);
    expect(sorted.past.map((r) => r.id), ['done']);
  });

  test('the next step speaks to the traveller only on their own trip', () {
    final r = request(status: RequestStatus.assigned, trip: trip());
    expect(nextStep(r), startsWith('Be at the pickup tomorrow at'));
    expect(nextStep(r, mine: false), startsWith('Pickup is tomorrow at'));
  });

  test('ending a trip reloads its map and drops the old estimate', () async {
    final ended = request(status: RequestStatus.completed, trip: trip());
    final tripId = ended.trip!.id;
    final dio = Dio()
      ..interceptors.add(
        InterceptorsWrapper(
          onRequest: (o, h) => h.resolve(
            Response(requestOptions: o, statusCode: 200, data: ended.toJson()),
          ),
        ),
      );
    var loads = 0;
    final box = ProviderContainer(
      overrides: [
        apiProvider.overrideWithValue(PrismgoApi(dio: dio)),
        tripTrackProvider.overrideWith((ref, id) async {
          loads++;
          return track();
        }),
      ],
    );
    addTearDown(box.dispose);
    box.listen(tripTrackProvider(tripId), (_, _) {});
    applyVehiclePosition(box.read(Provider((ref) => ref)), {
      'tripId': tripId,
      'lat': 26.7,
      'lng': 88.4,
      'recordedAt': '2026-12-25T06:00:00Z',
      'etaMinutes': 9,
      'etaTo': 'drop',
    });
    expect(box.read(liveFixProvider(tripId))?.etaMinutes, 9);

    await box.read(requestActionsProvider).end(tripId);
    await box.read(tripTrackProvider(tripId).future);
    expect(loads, 2);
    expect(box.read(liveFixProvider(tripId)), isNull);
  });

  test('number plates are spaced as painted; odd ones are left alone', () {
    expect(plateText('WB74BS4165'), 'WB 74 BS 4165');
    expect(plateText('WB73L9779'), 'WB 73 L 9779');
    expect(plateText('TEMP-1'), 'TEMP-1');
  });

  test('colours match the web app', () {
    final css = File('../web/src/index.css').readAsStringSync();
    // The first value in the file is light, the second dark.
    List<int> web(String name) => [
      for (final m in RegExp(
        '--c-$name:\\s*#([0-9a-fA-F]{6});',
      ).allMatches(css))
        int.parse('FF${m[1]}', radix: 16),
    ];
    final pairs = <String, Color Function(Tokens)>{
      'canvas': (t) => t.canvas,
      'surface': (t) => t.surface,
      'sunken': (t) => t.sunken,
      'line': (t) => t.line,
      'line-strong': (t) => t.lineStrong,
      'fg': (t) => t.fg,
      'fg-2': (t) => t.fg2,
      'fg-3': (t) => t.fg3,
      'route': (t) => t.route,
      'route-soft': (t) => t.routeSoft,
      'wait': (t) => t.wait,
      'wait-soft': (t) => t.waitSoft,
      'bad': (t) => t.bad,
      'bad-soft': (t) => t.badSoft,
      'sign': (t) => t.sign,
    };
    for (final MapEntry(key: name, value: get) in pairs.entries) {
      final values = web(name);
      expect(values.first, get(Tokens.light).toARGB32(), reason: 'light $name');
      expect(values.last, get(Tokens.dark).toARGB32(), reason: 'dark $name');
    }
  });
}
