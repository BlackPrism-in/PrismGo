import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:latlong2/latlong.dart';
import 'package:prismgo_api/prismgo_api.dart';

import '../../app/theme.dart';
import '../../core/api.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import 'map_parts.dart';

/// Every vehicle and its last position. Refreshed while the map is open.
final fleetProvider = FutureProvider.autoDispose<List<LiveVehicleDto>>((
  ref,
) async {
  final timer = Timer(const Duration(seconds: 15), ref.invalidateSelf);
  ref.onDispose(timer.cancel);
  final res = await ref
      .watch(apiProvider)
      .getLiveApi()
      .liveControllerVehicles();
  return res.data ?? const [];
});

/// A booking from an earlier day that never started isn't what the vehicle is doing now.
LiveTripDto? _currentTrip(LiveVehicleDto v) {
  final trip = v.trip;
  if (trip == null || trip.status == LiveTripStatus.inProgress) return trip;
  final cutoff = DateTime.now().subtract(const Duration(hours: 12));
  return trip.scheduledStart.isBefore(cutoff) ? null : trip;
}

enum _State { onTrip, free, stale }

_State _stateOf(LiveVehicleDto v) => v.stale
    ? _State.stale
    : v.trip?.status == LiveTripStatus.inProgress
    ? _State.onTrip
    : _State.free;

class FleetMapScreen extends ConsumerStatefulWidget {
  const FleetMapScreen({super.key});

  @override
  ConsumerState<FleetMapScreen> createState() => _FleetMapScreenState();
}

class _FleetMapScreenState extends ConsumerState<FleetMapScreen> {
  final _map = MapController();
  String? _focused;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  void _focus(LiveVehicleDto v) {
    final p = v.position;
    if (p == null) return;
    setState(() => _focused = v.id);
    _map.move(LatLng(p.lat.toDouble(), p.lng.toDouble()), 14);
  }

  @override
  Widget build(BuildContext context) {
    final fleet = ref.watch(fleetProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Live map')),
      body: fleet.when(
        skipLoadingOnReload: true,
        skipLoadingOnRefresh: true,
        skipError: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.cloud_off_outlined,
          message: errorMessage(e),
          action: OutlinedButton(
            onPressed: () => ref.invalidate(fleetProvider),
            child: const Text('Try again'),
          ),
        ),
        data: _body,
      ),
    );
  }

  Widget _body(List<LiveVehicleDto> all) {
    if (all.isEmpty) {
      return const EmptyState(
        icon: Icons.directions_car_outlined,
        message:
            'Vehicles show here once they are added in the web app and '
            'their GPS tracker is linked.',
      );
    }
    final vehicles = [...all]
      ..sort((a, b) => _stateOf(a).index.compareTo(_stateOf(b).index));
    final located = vehicles.where((v) => v.position != null).toList();
    LatLng at(LiveVehicleDto v) =>
        LatLng(v.position!.lat.toDouble(), v.position!.lng.toDouble());
    final points = located.map(at).toList();

    return Column(
      children: [
        Expanded(
          flex: 5,
          child: FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: points.length == 1 ? points.first : siliguri,
              initialZoom: points.length == 1 ? 14 : 12,
              initialCameraFit: points.length < 2
                  ? null
                  : CameraFit.coordinates(
                      coordinates: points,
                      padding: const EdgeInsets.all(56),
                      maxZoom: 15,
                    ),
            ),
            children: [
              streetTiles(context),
              MarkerLayer(
                markers: [
                  for (final v in located)
                    Marker(
                      point: at(v),
                      width: 160,
                      height: 66,
                      child: GestureDetector(
                        onTap: () => _focus(v),
                        child: Column(
                          children: [
                            SizedBox.square(
                              dimension: 34,
                              child: VehicleDot(
                                color: switch (_stateOf(v)) {
                                  _State.onTrip => Tokens.action,
                                  _State.free => Tokens.mint,
                                  _State.stale => Tokens.mapStale,
                                },
                                heading: v.position!.heading?.toDouble(),
                              ),
                            ),
                            const SizedBox(height: 2),
                            // Markers have a fixed size; shrink, never cut the number.
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Plate(v.regNo),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const MapCredit(),
            ],
          ),
        ),
        Expanded(
          flex: 4,
          child: ListView.separated(
            padding: const EdgeInsets.only(bottom: 16),
            itemCount: vehicles.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, i) => _VehicleTile(
              vehicle: vehicles[i],
              focused: vehicles[i].id == _focused,
              onTap: vehicles[i].position == null
                  ? null
                  : () => _focus(vehicles[i]),
            ),
          ),
        ),
      ],
    );
  }
}

class _VehicleTile extends StatelessWidget {
  const _VehicleTile({
    required this.vehicle,
    required this.focused,
    required this.onTap,
  });

  final LiveVehicleDto vehicle;
  final bool focused;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final v = vehicle;
    final t = context.tokens;
    final trip = _currentTrip(v);
    final tag = switch (_stateOf(v)) {
      _State.onTrip => Tag(
        'On a trip',
        background: t.actionSoft,
        color: t.actionInk,
      ),
      _State.free => Tag('Free', background: t.routeSoft, color: t.route),
      _State.stale => Tag('No recent GPS', background: t.sunken, color: t.fg2),
    };
    return Material(
      color: focused ? t.routeSoft : t.surface,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(children: [Plate(v.regNo), const Spacer(), tag]),
              const SizedBox(height: 6),
              if (trip != null)
                InkWell(
                  onTap: () => context.push('/requests/${trip.requestId}'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      trip.status == LiveTripStatus.inProgress
                          ? '${trip.requesterName}, to ${trip.dropAddress}'
                                '${trip.etaMinutes == null ? '' : ', about ${trip.etaMinutes} min'}'
                          : '${trip.requesterName}, pickup '
                                '${formatDateTime(trip.scheduledStart)}',
                      style: context.text.titleSmall?.copyWith(color: t.route),
                    ),
                  ),
                ),
              Text(
                v.position != null
                    ? 'Position from ${timeAgo(v.position!.recordedAt)}'
                    : v.gpsDeviceId != null
                    ? 'Tracker linked, no position yet'
                    : 'No tracker linked',
                style: context.text.bodySmall,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
