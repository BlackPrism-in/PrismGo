import 'package:flutter/material.dart';
import 'package:prismgo_api/prismgo_api.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/theme.dart';
import 'format.dart';
import 'motion.dart';
import 'trip.dart';

/// White panel with a hairline edge; the only container in the app.
class Panel extends StatelessWidget {
  const Panel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Material(
      color: t.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: t.line),
        borderRadius: radiusPanel,
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Status in the words the person cares about.
class StatusPill extends StatelessWidget {
  const StatusPill(this.status, {super.key});

  final RequestStatus status;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final (bg, fg) = switch (status) {
      RequestStatus.pendingApproval ||
      RequestStatus.approved => (t.waitSoft, t.wait),
      RequestStatus.rejected => (t.badSoft, t.bad),
      RequestStatus.assigned ||
      RequestStatus.inProgress => (t.routeSoft, t.route),
      _ => (t.sunken, t.fg2),
    };
    return Tag(statusLabel(status), background: bg, color: fg);
  }
}

class Tag extends StatelessWidget {
  const Tag(
    this.label, {
    super.key,
    required this.background,
    required this.color,
  });

  final String label;
  final Color background;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(8, 5, 8, 3),
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(4),
    ),
    child: Text(label, style: context.text.labelMedium?.copyWith(color: color)),
  );
}

/// The vehicle's number plate, drawn like the real thing, because that is what
/// people look for at the gate. A plate is white in light and dark.
class Plate extends StatelessWidget {
  const Plate(this.regNo, {super.key, this.large = false});

  final String regNo;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final size = large ? 22.0 : 14.0;
    return Semantics(
      label: 'Number plate $regNo',
      excludeSemantics: true,
      child: DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(
            color: const Color(0xFF1B1B1B),
            width: large ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: ColoredBox(
            color: Colors.white,
            child: DecoratedBox(
              decoration: BoxDecoration(
                border: Border(
                  left: BorderSide(
                    color: const Color(0xFF1D4F9E),
                    width: size * 0.6,
                  ),
                ),
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  // A border doesn't push its child in: strip first, then the gap.
                  size * 1.1,
                  size * 0.4,
                  size * 0.55,
                  size * 0.2,
                ),
                child: Text(
                  plateText(regNo),
                  maxLines: 1,
                  style: TextStyle(
                    fontFamily: 'Overpass',
                    fontSize: size,
                    height: 1.15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: size * 0.04,
                    color: const Color(0xFF1B1B1B),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pickup and drop, joined by the line the vehicle will drive.
class RouteLine extends StatelessWidget {
  const RouteLine({super.key, required this.pickup, required this.drop});

  final LocationDto pickup;
  final LocationDto drop;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    Widget stop(LocationDto p, String label, {required bool last}) {
      final place = splitPlace(p);
      return Semantics(
        label: label,
        child: Padding(
          padding: EdgeInsets.only(bottom: last ? 0 : 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(place.name, style: context.text.titleMedium),
              if (place.area.isNotEmpty)
                Text(place.area, style: context.text.bodySmall),
            ],
          ),
        ),
      );
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 5, bottom: 22),
            child: Column(
              children: [
                Container(
                  width: 13,
                  height: 13,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: t.route, width: 3),
                  ),
                ),
                Expanded(
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: 1),
                    duration: Duration(milliseconds: calm(context) ? 0 : 700),
                    curve: travel,
                    builder: (context, v, child) => Transform.scale(
                      scaleY: v,
                      alignment: Alignment.topCenter,
                      child: child,
                    ),
                    child: Container(
                      width: 3,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                      color: t.route,
                    ),
                  ),
                ),
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: Tokens.action,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                stop(pickup, 'Pickup', last: false),
                stop(drop, 'Drop', last: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Where a trip is between request and done. Trips that ended early show why instead.
class TripProgress extends StatelessWidget {
  const TripProgress(this.status, {super.key});

  final RequestStatus status;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final reached = stopReached(status);
    if (reached < 0) {
      return Align(alignment: Alignment.centerLeft, child: StatusPill(status));
    }
    final share = reached / (tripStops.length - 1);
    return Semantics(
      label: 'Progress: ${statusLabel(status)}',
      excludeSemantics: true,
      child: LayoutBuilder(
        builder: (context, box) {
          final column = box.maxWidth / tripStops.length;
          final road = box.maxWidth - column;
          return TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: share),
            duration: Duration(milliseconds: calm(context) ? 0 : 1100),
            curve: travel,
            builder: (context, v, _) => Stack(
              children: [
                Positioned(
                  left: column / 2,
                  top: 13,
                  width: road,
                  height: 4,
                  child: ColoredBox(color: t.line),
                ),
                Positioned(
                  left: column / 2,
                  top: 13,
                  width: road * v,
                  height: 4,
                  child: ColoredBox(color: t.route),
                ),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (i, label) in tripStops.indexed)
                      SizedBox(
                        width: column,
                        child: Column(
                          children: [
                            SizedBox(
                              height: 30,
                              child: Center(
                                child: Container(
                                  width: 13,
                                  height: 13,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(
                                      i == tripStops.length - 1 ? 3 : 7,
                                    ),
                                    color:
                                        v * (tripStops.length - 1) >= i - 0.02
                                        ? t.route
                                        : t.surface,
                                    border: Border.all(
                                      width: 3,
                                      color:
                                          v * (tripStops.length - 1) >= i - 0.02
                                          ? t.route
                                          : t.lineStrong,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            // One line each; shrinks rather than splitting a word.
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                label,
                                style: context.text.labelSmall?.copyWith(
                                  color: i == reached ? t.fg : t.fg3,
                                  fontWeight: i == reached
                                      ? FontWeight.w700
                                      : FontWeight.w400,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
                Positioned(
                  left: column / 2 + road * v - 21,
                  top: 0,
                  child: Container(
                    width: 42,
                    height: 30,
                    alignment: Alignment.center,
                    decoration: const ShapeDecoration(
                      color: Tokens.mapRoute,
                      shape: StadiumBorder(),
                    ),
                    child: const CarTop(width: 26),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Driver and plate: what someone needs at the kerb.
class VehicleRow extends StatelessWidget {
  const VehicleRow(this.trip, {super.key});

  final TripSummaryDto trip;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 12,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Plate(trip.vehicle.regNo, large: true),
            Text(
              '${trip.vehicle.type}, ${trip.vehicle.seats} seats',
              style: context.text.bodySmall,
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(trip.driver.name, style: context.text.titleMedium),
                  Text('Driver', style: context.text.bodySmall),
                ],
              ),
            ),
            OutlinedButton.icon(
              onPressed: () =>
                  launchUrl(Uri(scheme: 'tel', path: trip.driver.phone)),
              icon: const Icon(Icons.call, size: 18),
              label: const Text('Call'),
            ),
          ],
        ),
      ],
    );
  }
}

/// One trip on the board: time first, then the route, then who or which car.
class TripRow extends StatelessWidget {
  const TripRow({
    super.key,
    required this.request,
    required this.onTap,
    this.showRequester = false,
    this.showStatus = true,
    this.trailing,
  });

  final RequestDto request;
  final VoidCallback onTap;
  final bool showRequester;
  final bool showStatus;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final plate = r.trip != null && r.status != RequestStatus.cancelled
        ? r.trip!.vehicle.regNo
        : null;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: MediaQuery.textScalerOf(context).scale(78),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    formatTime(r.startAt),
                    style: context.text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(formatDay(r.startAt), style: context.text.bodySmall),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(routeTitle(r), style: context.text.titleSmall),
                  Text(
                    [
                      if (showRequester) r.requester.name,
                      people(r.passengers),
                      r.purpose,
                    ].join(', '),
                    style: context.text.bodySmall,
                  ),
                  if (showStatus || plate != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (showStatus) StatusPill(r.status),
                          if (plate != null) Plate(plate),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 8), trailing!],
          ],
        ),
      ),
    );
  }
}

/// Trips in one panel, divided by lines.
class TripBoard extends StatelessWidget {
  const TripBoard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Panel(
    padding: EdgeInsets.zero,
    child: Column(
      children: [
        for (final (i, c) in children.indexed) ...[
          if (i > 0) const Divider(),
          Arrive(index: i, child: c),
        ],
      ],
    ),
  );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.count, this.note});

  final String title;
  final int? count;
  final String? note;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 28, bottom: 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          count == null ? title : '$title ($count)',
          style: context.text.titleMedium,
        ),
        if (note != null)
          Text(
            note!,
            style: context.text.bodyMedium?.copyWith(color: context.tokens.fg2),
          ),
      ],
    ),
  );
}

/// Nothing here, inside a page: say why and offer the way forward.
class EmptyNote extends StatelessWidget {
  const EmptyNote(this.message, {super.key, this.action});

  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Panel(
    child: SizedBox(
      width: double.infinity,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: context.text.bodyMedium?.copyWith(color: context.tokens.fg2),
          ),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    ),
  );
}

/// Whole-screen message, for errors and screens with nothing to show.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 40, color: t.fg3),
            const SizedBox(height: 12),
            Text(
              message,
              textAlign: TextAlign.center,
              style: context.text.bodyLarge?.copyWith(color: t.fg2),
            ),
            if (action != null) ...[const SizedBox(height: 16), action!],
          ],
        ),
      ),
    );
  }
}

/// A short highlighted message inside a page.
class Notice extends StatelessWidget {
  const Notice(this.message, {super.key, this.bad = false, this.onTap});

  final String message;
  final bool bad;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    final color = bad ? t.bad : t.wait;
    return Material(
      color: bad ? t.badSoft : t.waitSoft,
      borderRadius: radiusControl,
      child: InkWell(
        borderRadius: radiusControl,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  message,
                  style: context.text.bodyMedium?.copyWith(color: color),
                ),
              ),
              if (onTap != null) Icon(Icons.chevron_right, color: color),
            ],
          ),
        ),
      ),
    );
  }
}

/// One-tap answers.
class ChoiceRow extends StatelessWidget {
  const ChoiceRow({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelected,
  });

  final List<String> options;
  final String? selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      for (final o in options)
        ChoiceChip(
          label: Text(o),
          selected: o == selected,
          onSelected: (_) => onSelected(o),
        ),
    ],
  );
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}
