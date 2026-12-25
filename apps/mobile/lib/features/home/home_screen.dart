import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:prismgo_api/prismgo_api.dart';

import '../../app/logo.dart';
import '../../app/theme.dart';
import '../../core/alerts.dart';
import '../../core/api.dart';
import '../../shared/format.dart';
import '../../shared/motion.dart';
import '../../shared/trip.dart';
import '../../shared/widgets.dart';
import '../approvals/approval_card.dart';
import '../requests/requests_providers.dart';
import 'account_sheet.dart';
import 'api_health.dart';

/// Each role's next job, first. People with two roles see both, most urgent on top.
class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.me});

  final MeDto me;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      appBar: AppBar(
        title: const Logo(fontSize: 22),
        actions: [
          IconButton(
            tooltip: 'Account',
            icon: const Icon(Icons.account_circle_outlined),
            onPressed: () => showAccountSheet(context, ref, me),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(requestsProvider);
          ref.invalidate(apiHealthProvider);
        },
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          children: [
            _Hero(me: me),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const _ApiStatus(),
                  if (ref.watch(alertsProvider).needsReminder)
                    Padding(
                      padding: const EdgeInsets.only(top: 16),
                      child: Notice(
                        'Alerts are not set up on this phone. Turn them on',
                        onTap: () => context.push('/alerts'),
                      ),
                    ),
                  if (canRequest(me)) ...[
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => context.push('/requests/new'),
                      icon: const Icon(Icons.add),
                      label: const Text('Request a vehicle'),
                    ),
                  ],
                  if (isHod(me)) const _ToApprove(),
                  if (isTransport(me)) const _TransportToday(),
                  if (canRequest(me)) const _MyTrips(),
                  if (isHod(me)) const _EarlierTrips(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Greeting and the day at a glance, continuing the green of the app bar.
class _Hero extends ConsumerWidget {
  const _Hero({required this.me});

  final MeDto me;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    List<RequestDto> of(RequestQuery q) =>
        ref.watch(requestsProvider(q)).value ?? const [];
    // Requesters see their own pickups; HODs and the transport desk, everyone's.
    final trips = isTransport(me)
        ? [...of(toAssignQuery), ...of(bookedQuery), ...of(onRoadQuery)]
        : of(
            isHod(me) ? approvalsListQuery : myRequestsQuery,
          ).where((r) => stopReached(r.status) >= 1);
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
      decoration: BoxDecoration(
        color: context.tokens.sign,
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Hello, ${me.name.split(' ').first}',
            style: context.text.displaySmall?.copyWith(color: Tokens.onSign),
          ),
          Text(
            DateFormat('EEEE, d MMMM').format(DateTime.now()),
            style: context.text.bodyLarge?.copyWith(color: Tokens.onSign2),
          ),
          const SizedBox(height: 14),
          DayRail(
            pickups: [
              for (final r in trips)
                if (formatDay(r.startAt) == 'Today')
                  (
                    at: r.startAt.toLocal(),
                    label: '${formatTime(r.startAt)}, ${routeTitle(r)}',
                    onTap: () => context.push('/requests/${r.id}'),
                  ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ToApprove extends ConsumerWidget {
  const _ToApprove();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(requestsProvider(pendingApprovalsQuery));
    final list = sortTrips(pending.value ?? const []).upcoming;
    if (list.isEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SectionTitle('Waiting for your approval'),
          if (pending.hasError)
            Notice(errorMessage(pending.error!), bad: true)
          else if (pending.value == null)
            const _Loading()
          else
            const EmptyNote(
              "You're all caught up. New requests appear here on their own.",
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle('Waiting for your approval', count: list.length),
        for (final r in list.take(2))
          ApprovalCard(key: ValueKey(r.id), request: r),
        if (list.length > 2)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => context.go('/approvals'),
              child: Text('See all ${list.length}'),
            ),
          ),
      ],
    );
  }
}

class _TransportToday extends ConsumerWidget {
  const _TransportToday();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final toAssign = ref.watch(requestsProvider(toAssignQuery));
    final booked = ref.watch(requestsProvider(bookedQuery)).value;
    final driving = ref.watch(requestsProvider(onRoadQuery)).value ?? const [];
    final waiting = sortTrips(toAssign.value ?? const []).upcoming;
    final today = sortTrips(
      booked ?? const [],
    ).upcoming.where((r) => formatDay(r.startAt) == 'Today').toList();

    Widget board(List<RequestDto> list) => TripBoard(
      children: [
        for (final r in list)
          TripRow(
            request: r,
            showRequester: true,
            showStatus: false,
            onTap: () => context.push('/requests/${r.id}'),
          ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle('Needs a vehicle', count: waiting.length),
        if (toAssign.hasError)
          Notice(errorMessage(toAssign.error!), bad: true)
        else if (toAssign.value == null)
          const _Loading()
        else if (waiting.isEmpty)
          const EmptyNote('Every approved trip has a vehicle.')
        else
          TripBoard(
            children: [
              for (final r in waiting.take(5))
                TripRow(
                  request: r,
                  showRequester: true,
                  showStatus: false,
                  onTap: () => context.push('/requests/${r.id}/assign'),
                  trailing: Icon(
                    Icons.chevron_right,
                    color: context.tokens.route,
                  ),
                ),
            ],
          ),
        if (driving.isNotEmpty) ...[
          SectionTitle('On the road now', count: driving.length),
          board(driving),
        ],
        if (today.isNotEmpty) ...[
          SectionTitle('Leaving later today', count: today.length),
          board(today),
        ],
      ],
    );
  }
}

/// Trips an HOD asked for before they became one, until they're over.
class _EarlierTrips extends ConsumerWidget {
  const _EarlierTrips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(requestsProvider(myRequestsQuery)).value;
    final trips = sortTrips(
      mine ?? const [],
    ).upcoming.where((r) => r.status != RequestStatus.draft).toList();
    if (trips.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Your own trips'),
        TripBoard(
          children: [
            for (final r in trips)
              TripRow(
                request: r,
                onTap: () => context.push('/requests/${r.id}'),
              ),
          ],
        ),
      ],
    );
  }
}

class _MyTrips extends ConsumerWidget {
  const _MyTrips();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = ref.watch(requestsProvider(myRequestsQuery));
    final trips = sortTrips(mine.value ?? const []);
    final next = trips.upcoming.firstOrNull;
    final later = trips.upcoming.skip(1).take(4).toList();
    final lapsed = trips.lapsed.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SectionTitle('Your next trip'),
        if (mine.hasError)
          Notice(errorMessage(mine.error!), bad: true)
        else if (mine.value == null)
          const _Loading()
        else if (next == null)
          const EmptyNote(
            'Nothing booked. Say where and when, and an HOD will approve it.',
          )
        else
          TripTicket(request: next),
        if (later.isNotEmpty) ...[
          const SectionTitle('After that'),
          TripBoard(
            children: [
              for (final r in later)
                TripRow(
                  request: r,
                  onTap: () => context.push('/requests/${r.id}'),
                ),
            ],
          ),
        ],
        if (lapsed > 0) ...[
          const SizedBox(height: 16),
          Notice(
            lapsed == 1
                ? "1 request passed its pickup time and didn't run."
                : "$lapsed requests passed their pickup time and didn't run.",
            onTap: () => context.go('/requests'),
          ),
        ],
      ],
    );
  }
}

/// The trip someone is about to take.
class TripTicket extends StatelessWidget {
  const TripTicket({super.key, required this.request});

  final RequestDto request;

  @override
  Widget build(BuildContext context) {
    final r = request;
    final t = context.tokens;
    return Panel(
      padding: EdgeInsets.zero,
      child: InkWell(
        onTap: () => context.push('/requests/${r.id}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Text(
                        formatTime(r.startAt),
                        style: context.text.headlineMedium,
                      ),
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          formatDay(r.startAt),
                          style: context.text.titleMedium?.copyWith(
                            color: t.fg2,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  RouteLine(pickup: r.pickup, drop: r.drop),
                  const SizedBox(height: 18),
                  TripProgress(r.status),
                  const SizedBox(height: 14),
                  Text(
                    nextStep(r),
                    style: context.text.bodyMedium?.copyWith(color: t.fg2),
                  ),
                ],
              ),
            ),
            if (r.trip != null)
              Container(
                color: t.sunken,
                padding: const EdgeInsets.all(16),
                child: VehicleRow(r.trip!),
              ),
          ],
        ),
      ),
    );
  }
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(24),
    child: Center(child: CircularProgressIndicator()),
  );
}

/// Silent while everything works; says what is affected when it doesn't.
class _ApiStatus extends ConsumerWidget {
  const _ApiStatus();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final message = switch (ref.watch(apiHealthProvider).value) {
      ApiHealth.degraded =>
        'PrismGo is having trouble. Updates and alerts may be late.',
      ApiHealth.unreachable =>
        "Can't reach PrismGo. What you see may be out of date.",
      _ => null,
    };
    if (message == null) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Notice(message),
    );
  }
}
