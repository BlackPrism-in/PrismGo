import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:prismgo_api/prismgo_api.dart';

import '../../app/theme.dart';
import '../../core/api.dart';
import '../../shared/format.dart';
import '../../shared/motion.dart';
import '../../shared/trip.dart';
import '../../shared/widgets.dart';
import '../requests/requests_providers.dart';

/// Pick a vehicle and driver for a request, or change them.
class AssignScreen extends ConsumerWidget {
  const AssignScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(requestProvider(id))
        .when(
          skipLoadingOnReload: true,
          data: (r) => _AssignForm(request: r),
          loading: () => Scaffold(
            appBar: AppBar(title: const Text('Assign a vehicle')),
            body: const Center(child: CircularProgressIndicator()),
          ),
          error: (e, _) => Scaffold(
            appBar: AppBar(title: const Text('Assign a vehicle')),
            body: EmptyState(
              icon: Icons.error_outline,
              message: errorMessage(e),
            ),
          ),
        );
  }
}

class _AssignForm extends ConsumerStatefulWidget {
  const _AssignForm({required this.request});

  final RequestDto request;

  @override
  ConsumerState<_AssignForm> createState() => _AssignFormState();
}

class _AssignFormState extends ConsumerState<_AssignForm> {
  late final TripSummaryDto? _current = widget.request.trip;
  late String? _vehicleId = _current?.vehicle.id;
  late String? _driverId = _current?.driver.id;

  /// The driver was filled in, so picking another vehicle may change it again.
  bool _suggested = false;
  bool _busy = false;
  String? _error;

  late final AvailabilityQuery _query = (
    from: _current?.scheduledStart ?? widget.request.startAt,
    to: endsAt(widget.request),
    passengers: widget.request.passengers,
  );

  /// A trip's own booking shows as a conflict when changing it; treat it as free.
  bool _free(bool available, ConflictDto? c) =>
      available || c?.requestId == widget.request.id;

  void _pickVehicle(String id, List<AvailableDriverDto> drivers) {
    setState(() {
      _vehicleId = id;
      final usual = drivers
          .where(
            (d) => d.defaultVehicleId == id && _free(d.available, d.conflict),
          )
          .firstOrNull;
      if (usual != null && (_driverId == null || _suggested)) {
        _driverId = usual.id;
        _suggested = true;
      }
    });
  }

  Future<void> _save() async {
    final r = widget.request;
    final actions = ref.read(requestActionsProvider);
    final messenger = ScaffoldMessenger.of(context);
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      if (_current == null) {
        await actions.assign(r.id, _vehicleId!, _driverId!);
      } else {
        await actions.reassign(
          _current.id,
          vehicleId: _vehicleId == _current.vehicle.id ? null : _vehicleId,
          driverId: _driverId == _current.driver.id ? null : _driverId,
        );
      }
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              _current == null
                  ? 'Vehicle booked for ${r.requester.name}'
                  : 'Changed ${r.code}. Everyone has been told.',
            ),
          ),
        );
      if (mounted) context.pop();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = errorMessage(e);
        _busy = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final t = context.tokens;
    final availability = ref.watch(availabilityProvider(_query));
    final unchanged =
        _current != null &&
        _vehicleId == _current.vehicle.id &&
        _driverId == _current.driver.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _current == null ? 'Assign a vehicle' : 'Change vehicle or driver',
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        children: [
          Text(
            '${formatDay(_query.from)}, ${formatTime(_query.from)} '
            'to ${formatTime(_query.to)}',
            style: context.text.titleLarge,
          ),
          Text(
            '${r.requester.name}, ${people(r.passengers)}',
            style: context.text.bodyMedium?.copyWith(color: t.fg2),
          ),
          const SizedBox(height: 14),
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                RouteLine(pickup: r.pickup, drop: r.drop),
                if (r.notes != null) ...[
                  const SizedBox(height: 12),
                  Text(r.notes!),
                ],
              ],
            ),
          ),
          ...availability.when(
            skipLoadingOnReload: true,
            loading: () => const [
              Padding(
                padding: EdgeInsets.all(32),
                child: Center(child: CircularProgressIndicator()),
              ),
            ],
            error: (e, _) => [
              const SizedBox(height: 16),
              Notice(errorMessage(e), bad: true),
            ],
            data: (a) => _choices(context, a),
          ),
          if (_error != null) ...[
            const SizedBox(height: 16),
            Notice(_error!, bad: true),
          ],
        ],
      ),
      bottomNavigationBar: Material(
        color: t.surface,
        shape: Border(top: BorderSide(color: t.line)),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: FilledButton(
              onPressed:
                  _busy || unchanged || _vehicleId == null || _driverId == null
                  ? null
                  : _save,
              child: Text(
                _busy
                    ? 'Saving…'
                    : _vehicleId == null
                    ? 'Choose a vehicle'
                    : _driverId == null
                    ? 'Choose a driver'
                    : _current == null
                    ? 'Book this vehicle'
                    : 'Save change',
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _choices(BuildContext context, AvailabilityDto a) {
    // Usable first, so the answer is at the top of a long fleet.
    final vehicles = [
      for (final v in a.vehicles)
        (v: v, usable: _free(v.available, v.conflict) && v.fits),
    ]..sort((x, y) => (y.usable ? 1 : 0) - (x.usable ? 1 : 0));
    final drivers = [
      for (final d in a.drivers) (d: d, free: _free(d.available, d.conflict)),
    ]..sort((x, y) => (y.free ? 1 : 0) - (x.free ? 1 : 0));

    return [
      const SectionTitle('Vehicle'),
      if (vehicles.isEmpty)
        const EmptyNote('No vehicles yet. Add them in the web app.'),
      for (final (:v, :usable) in vehicles)
        _Option(
          selected: v.id == _vehicleId,
          enabled: usable,
          onTap: () => _pickVehicle(v.id, a.drivers),
          note: !_free(v.available, v.conflict)
              ? 'On ${v.conflict?.requestCode ?? 'another trip'}'
              : !v.fits
              ? 'Only ${v.seats} seats'
              : '${v.type}, ${v.seats} seats',
          child: Plate(v.regNo),
        ),
      const SectionTitle('Driver'),
      if (drivers.isEmpty)
        const EmptyNote('No drivers yet. Add them in the web app.'),
      for (final (:d, :free) in drivers)
        _Option(
          selected: d.id == _driverId,
          enabled: free,
          onTap: () => setState(() {
            _driverId = d.id;
            _suggested = false;
          }),
          note: !free
              ? 'On ${d.conflict?.requestCode ?? 'another trip'}'
              : _vehicleId != null && d.defaultVehicleId == _vehicleId
              ? 'Usually drives this'
              : 'Free',
          child: Text(d.name, style: context.text.titleSmall),
        ),
    ];
  }
}

class _Option extends StatelessWidget {
  const _Option({
    required this.selected,
    required this.enabled,
    required this.onTap,
    required this.note,
    required this.child,
  });

  final bool selected;
  final bool enabled;
  final VoidCallback onTap;
  final String note;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Semantics(
        inMutuallyExclusiveGroup: true,
        checked: selected,
        enabled: enabled,
        child: Material(
          color: selected
              ? t.routeSoft
              : enabled
              ? t.surface
              : t.sunken,
          shape: RoundedRectangleBorder(
            borderRadius: radiusControl,
            side: BorderSide(
              color: selected ? t.route : t.line,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: radiusControl,
            onTap: enabled
                ? () {
                    HapticFeedback.selectionClick();
                    onTap();
                  }
                : null,
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  // The tick that lands on the chosen row.
                  AnimatedContainer(
                    duration: Duration(milliseconds: calm(context) ? 0 : 320),
                    curve: travel,
                    width: selected ? 38 : 0,
                    height: 26,
                    alignment: Alignment.centerLeft,
                    clipBehavior: Clip.hardEdge,
                    decoration: const BoxDecoration(),
                    child: AnimatedScale(
                      scale: selected ? 1 : 0,
                      duration: Duration(milliseconds: calm(context) ? 0 : 380),
                      curve: land,
                      child: const CircleAvatar(
                        radius: 13,
                        backgroundColor: Tokens.action,
                        child: Icon(
                          Icons.check_rounded,
                          size: 19,
                          color: Tokens.onAction,
                        ),
                      ),
                    ),
                  ),
                  // Long names wrap; the note takes what is left.
                  Expanded(
                    flex: 3,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Opacity(opacity: enabled ? 1 : 0.6, child: child),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: Text(
                      note,
                      textAlign: TextAlign.end,
                      style: context.text.bodySmall?.copyWith(color: t.fg2),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
