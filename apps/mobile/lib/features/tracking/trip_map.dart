import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:prismgo_api/prismgo_api.dart';

import '../../app/theme.dart';
import '../../core/api.dart';
import '../../shared/format.dart';
import '../../shared/widgets.dart';
import 'map_parts.dart';
import 'trip_track.dart';

/// Pickup, drop, driven path and the live vehicle for one trip.
/// OpenStreetMap tiles until the Google Maps key is configured.
class TripMapCard extends ConsumerWidget {
  const TripMapCard({super.key, required this.tripId});

  final String tripId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final track = ref.watch(tripTrackProvider(tripId));
    final fix = ref.watch(liveFixProvider(tripId));

    return Panel(
      padding: EdgeInsets.zero,
      child: track.when(
        loading: () => const SizedBox(
          height: 260,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (e, _) => Padding(
          padding: const EdgeInsets.all(16),
          child: Text("The map can't load: ${errorMessage(e)}"),
        ),
        data: (t) => _MapBody(track: t, fix: fix),
      ),
    );
  }
}

class _MapBody extends StatelessWidget {
  const _MapBody({required this.track, required this.fix});

  final TripTrackDto track;
  final LiveFix? fix;

  @override
  Widget build(BuildContext context) {
    LatLng ll(num lat, num lng) => LatLng(lat.toDouble(), lng.toDouble());
    final pickup = ll(track.pickup.lat, track.pickup.lng);
    final drop = ll(track.drop.lat, track.drop.lng);
    final live =
        track.status == TripStatus.scheduled ||
        track.status == TripStatus.inProgress;
    final path = [
      for (final p in track.points) ll(p.lat, p.lng),
      ...?fix?.extraPath,
    ];
    final vehicle =
        fix?.position ??
        (track.position == null
            ? null
            : ll(track.position!.lat, track.position!.lng));
    final heading = fix?.heading ?? track.position?.heading?.toDouble();
    final eta = fix?.etaMinutes ?? track.etaMinutes?.toInt();
    final etaTo = fix?.etaTo ?? track.etaTo.value;
    final updated = fix?.recordedAt ?? track.position?.recordedAt;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (live)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  vehicle == null
                      ? 'The vehicle shows here once its GPS sends a position.'
                      : eta != null
                      ? 'About $eta min to $etaTo'
                      : 'Live position',
                  style: vehicle == null
                      ? context.text.bodyMedium
                      : context.text.titleMedium,
                ),
                if (updated != null)
                  Text(
                    'Updated ${timeAgo(updated)}. Times are estimates.',
                    style: context.text.bodySmall,
                  ),
              ],
            ),
          ),
        SizedBox(
          height: 260,
          child: FlutterMap(
            options: MapOptions(
              initialCameraFit: CameraFit.coordinates(
                coordinates: [pickup, drop, ?vehicle],
                padding: const EdgeInsets.all(40),
                maxZoom: 15,
              ),
              // One finger scrolls the page this map sits in; two move the map.
              interactionOptions: const InteractionOptions(
                flags:
                    InteractiveFlag.pinchZoom |
                    InteractiveFlag.pinchMove |
                    InteractiveFlag.doubleTapZoom,
              ),
            ),
            children: [
              const StreetTiles(),
              PolylineLayer(
                polylines: [
                  Polyline(
                    points: [pickup, drop],
                    color: Tokens.mapPlanned,
                    strokeWidth: 2,
                    pattern: StrokePattern.dashed(segments: const [8, 8]),
                  ),
                  if (path.length > 1)
                    Polyline(
                      points: path,
                      color: Tokens.mapRoute,
                      strokeWidth: 5,
                    ),
                ],
              ),
              MarkerLayer(
                markers: [
                  _stop(pickup, 'P', Colors.white, Tokens.mapRoute),
                  _stop(drop, 'D', Tokens.mapRoute, Colors.white),
                ],
              ),
              if (vehicle != null && live)
                GlidingMarker(
                  point: vehicle,
                  marker: (now) => Marker(
                    point: now,
                    width: 34,
                    height: 34,
                    child: VehicleDot(
                      color: track.status == TripStatus.inProgress
                          ? Tokens.action
                          : Tokens.mint,
                      heading: heading,
                    ),
                  ),
                ),
              const MapCredit(),
            ],
          ),
        ),
      ],
    );
  }

  Marker _stop(LatLng at, String label, Color bg, Color fg) => Marker(
    point: at,
    width: 28,
    height: 28,
    child: Container(
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
        border: Border.all(color: Tokens.ink, width: 1.5),
      ),
      alignment: Alignment.center,
      child: Text(
        label,
        style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: 12),
      ),
    ),
  );
}
