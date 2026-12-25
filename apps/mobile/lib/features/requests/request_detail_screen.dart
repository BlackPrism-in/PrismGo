import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:prismgo_api/prismgo_api.dart';

import '../../app/theme.dart';
import '../../core/api.dart';
import '../../shared/format.dart';
import '../../shared/trip.dart';
import '../../shared/widgets.dart';
import '../auth/session_controller.dart';
import '../tracking/trip_map.dart';
import 'decision_sheet.dart';
import 'requests_providers.dart';

class RequestDetailScreen extends ConsumerWidget {
  const RequestDetailScreen({super.key, required this.id});

  final String id;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(requestProvider(id));
    final t = context.tokens;
    return Scaffold(
      appBar: AppBar(title: Text(async.value?.code ?? 'Trip')),
      body: async.when(
        skipLoadingOnReload: true,
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => EmptyState(
          icon: Icons.error_outline,
          message: errorMessage(e),
          action: OutlinedButton(
            onPressed: () => ref.invalidate(requestProvider(id)),
            child: const Text('Try again'),
          ),
        ),
        data: (r) => RefreshIndicator(
          onRefresh: () => ref.refresh(requestProvider(id).future),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
            children: [
              Text(
                '${formatDay(r.startAt)}, ${formatTime(r.startAt)}',
                style: context.text.headlineSmall,
              ),
              Text(
                r.requester.name,
                style: context.text.bodyMedium?.copyWith(color: t.fg2),
              ),
              const SizedBox(height: 16),
              Panel(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TripProgress(r.status),
                    const SizedBox(height: 14),
                    Text(
                      nextStep(
                        r,
                        mine:
                            ref.watch(sessionControllerProvider).value?.id ==
                            r.requester.id,
                      ),
                      style: context.text.bodyMedium?.copyWith(color: t.fg2),
                    ),
                    if (r.trip != null) ...[
                      const SizedBox(height: 16),
                      const Divider(),
                      const SizedBox(height: 16),
                      VehicleRow(r.trip!),
                    ],
                  ],
                ),
              ),
              if (r.trip != null &&
                  (r.status == RequestStatus.assigned ||
                      r.status == RequestStatus.inProgress ||
                      r.status == RequestStatus.completed)) ...[
                const SizedBox(height: 12),
                TripMapCard(tripId: r.trip!.id),
              ],
              const SizedBox(height: 12),
              _Details(request: r),
              _SecondaryActions(request: r),
              const SectionTitle('History'),
              Panel(
                child: Column(
                  children: [
                    for (final (i, e) in r.timeline.reversed.indexed)
                      _TimelineRow(
                        entry: e,
                        latest: i == 0,
                        last: i == r.timeline.length - 1,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: async.value == null
          ? null
          : _MainActions(request: async.value!),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.request});

  final RequestDto request;

  @override
  Widget build(BuildContext context) {
    final r = request;
    Widget row(String label, String value) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 104,
            child: Text(label, style: context.text.bodySmall),
          ),
          Expanded(child: Text(value, style: context.text.titleSmall)),
        ],
      ),
    );
    return Panel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RouteLine(pickup: r.pickup, drop: r.drop),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 4),
          row(
            'Return',
            r.returnAt == null ? 'One way' : formatDateTime(r.returnAt!),
          ),
          row('Passengers', people(r.passengers)),
          row('Purpose', r.purpose),
          if (r.notes != null) row('Notes', r.notes!),
        ],
      ),
    );
  }
}

/// Runs one API action at a time and says how it went.
mixin _Runs<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  bool busy = false;

  Future<void> run(
    Future<RequestDto> Function(RequestActions) call,
    String done,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => busy = true);
    String message;
    try {
      await call(ref.read(requestActionsProvider));
      message = done;
    } catch (e) {
      message = errorMessage(e);
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    if (mounted) setState(() => busy = false);
  }
}

/// The next step for this person, pinned within reach of a thumb.
class _MainActions extends ConsumerStatefulWidget {
  const _MainActions({required this.request});

  final RequestDto request;

  @override
  ConsumerState<_MainActions> createState() => _MainActionsState();
}

class _MainActionsState extends ConsumerState<_MainActions>
    with _Runs<_MainActions> {
  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final t = context.tokens;
    bool can(String a) => r.actions.contains(a);
    VoidCallback? when(VoidCallback f) => busy ? null : f;

    final buttons = <Widget>[
      if (can('approve'))
        FilledButton(
          onPressed: when(
            () => run(
              (a) => a.approve(r.id, null),
              "Approved ${r.requester.name}'s trip",
            ),
          ),
          child: const Text('Approve'),
        ),
      if (can('reject'))
        OutlinedButton(
          onPressed: when(() => showDecisionSheet(context, r, Decision.reject)),
          child: const Text('Decline'),
        ),
      if (can('submit'))
        FilledButton(
          onPressed: when(
            () => run((a) => a.submit(r.id), 'Submitted for approval'),
          ),
          child: const Text('Submit for approval'),
        ),
      if (can('assign'))
        FilledButton(
          onPressed: when(() => context.push('/requests/${r.id}/assign')),
          child: const Text('Assign a vehicle'),
        ),
      if (can('end'))
        FilledButton(
          onPressed: when(() => run((a) => a.end(r.trip!.id), 'Trip ended')),
          child: const Text('End trip'),
        ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();
    return Material(
      color: t.surface,
      shape: Border(top: BorderSide(color: t.line)),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Row(
            children: [
              for (final (i, b) in buttons.indexed) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(child: b),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Everything else the API says this person may do.
class _SecondaryActions extends ConsumerStatefulWidget {
  const _SecondaryActions({required this.request});

  final RequestDto request;

  @override
  ConsumerState<_SecondaryActions> createState() => _SecondaryActionsState();
}

class _SecondaryActionsState extends ConsumerState<_SecondaryActions>
    with _Runs<_SecondaryActions> {
  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final me = ref.watch(sessionControllerProvider).value;
    bool can(String a) => r.actions.contains(a);
    VoidCallback? when(VoidCallback f) => busy ? null : f;
    final over = {
      RequestStatus.completed,
      RequestStatus.rejected,
      RequestStatus.cancelled,
    }.contains(r.status);

    final buttons = <Widget>[
      if (can('edit'))
        OutlinedButton(
          onPressed: when(() => context.push('/requests/${r.id}/edit')),
          child: const Text('Edit'),
        ),
      if (can('approve'))
        OutlinedButton(
          onPressed: when(
            () => showDecisionSheet(context, r, Decision.approve),
          ),
          child: const Text('Approve with a note'),
        ),
      if (can('reassign'))
        OutlinedButton(
          onPressed: when(() => context.push('/requests/${r.id}/assign')),
          child: const Text('Change vehicle or driver'),
        ),
      if (can('start'))
        OutlinedButton(
          onPressed: when(
            () => run((a) => a.start(r.trip!.id), 'Trip started'),
          ),
          child: const Text('Start trip now'),
        ),
      if (over && me?.id == r.requester.id)
        OutlinedButton(
          onPressed: () => context.push('/requests/new?again=${r.id}'),
          child: const Text('Request again'),
        ),
      if (can('cancel'))
        TextButton(
          style: TextButton.styleFrom(foregroundColor: context.tokens.bad),
          onPressed: when(() => showDecisionSheet(context, r, Decision.cancel)),
          child: const Text('Cancel trip'),
        ),
    ];
    if (buttons.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Wrap(spacing: 8, runSpacing: 8, children: buttons),
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({
    required this.entry,
    required this.latest,
    required this.last,
  });

  final TimelineEntryDto entry;
  final bool latest;
  final bool last;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Column(
            children: [
              Container(
                margin: const EdgeInsets.only(top: 4),
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: latest ? t.route : t.surface,
                  border: Border.all(
                    color: latest ? t.route : t.lineStrong,
                    width: 2,
                  ),
                ),
              ),
              if (!last) Expanded(child: Container(width: 2, color: t.line)),
            ],
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: last ? 0 : 18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    timelineLabel(entry.type),
                    style: context.text.titleSmall,
                  ),
                  Text(
                    entry.actorName == null
                        ? formatDateTime(entry.at)
                        : '${formatDateTime(entry.at)} by ${entry.actorName}',
                    style: context.text.bodySmall,
                  ),
                  if (entry.note != null)
                    Text('“${entry.note!.replaceAll(' · ', ', ')}”'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
