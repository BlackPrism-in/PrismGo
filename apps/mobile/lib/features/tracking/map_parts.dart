import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../app/theme.dart';
import '../../core/preferences.dart';

/// Where the client's fleet runs; maps with markers fit to them instead.
const siliguri = LatLng(26.7187, 88.4250);

/// OpenStreetMap tiles until the Google Maps key is configured. Light or dark as
/// chosen in preferences.
class StreetTiles extends ConsumerWidget {
  const StreetTiles({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => TileLayer(
    urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
    userAgentPackageName: 'in.blackprism.prismgo',
    tileBuilder:
        ref.watch(preferencesProvider).mapIsDark(Theme.of(context).brightness)
        ? darkModeTileBuilder
        : null,
  );
}

/// Round vehicle marker; an arrow shows heading when it is known.
class VehicleDot extends StatelessWidget {
  const VehicleDot({super.key, required this.color, required this.heading});

  final Color color;
  final double? heading;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Vehicle',
    child: Container(
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: Tokens.ink, width: 2),
      ),
      child: heading == null
          ? const Icon(Icons.directions_car, size: 18, color: Tokens.ink)
          : Transform.rotate(
              angle: heading! * 3.1415926535 / 180,
              child: const Icon(Icons.navigation, size: 18, color: Tokens.ink),
            ),
    ),
  );
}

/// The credit OpenStreetMap asks for. Tapping opens their copyright page.
class MapCredit extends StatelessWidget {
  const MapCredit({super.key});

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.bottomRight,
    child: GestureDetector(
      onTap: () =>
          launchUrl(Uri.parse('https://www.openstreetmap.org/copyright')),
      child: Container(
        color: context.tokens.surface.withValues(alpha: 0.85),
        padding: const EdgeInsets.fromLTRB(6, 4, 6, 2),
        child: Text(
          '© OpenStreetMap contributors',
          style: context.text.labelSmall?.copyWith(color: context.tokens.fg2),
        ),
      ),
    ),
  );
}
