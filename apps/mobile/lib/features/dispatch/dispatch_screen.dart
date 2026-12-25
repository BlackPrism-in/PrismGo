import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:prismgo_api/prismgo_api.dart';

import '../../app/theme.dart';
import '../../core/api.dart';
import '../../shared/trip.dart';
import '../../shared/widgets.dart';
import '../requests/requests_providers.dart';

/// The transport desk on a phone: what needs a vehicle, what is out, what is booked.
class DispatchScreen extends ConsumerWidget {
  const DispatchScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    int count(RequestQuery q) => sortTrips(
      ref.watch(requestsProvider(q)).value ?? const [],
    ).upcoming.length;
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Dispatch'),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(text: 'Needs a vehicle (${count(toAssignQuery)})'),
              Tab(text: 'On the road (${count(onRoadQuery)})'),
              Tab(text: 'Booked (${count(bookedQuery)})'),
            ],
          ),
        ),
        body: const TabBarView(
          children: [
            _List(
              query: toAssignQuery,
              assign: true,
              empty:
                  'Every approved trip has a vehicle. New ones appear here '
                  'as soon as an HOD approves.',
            ),
            _List(
              query: onRoadQuery,
              empty:
                  'No vehicles are out. A trip moves here when its GPS '
                  'leaves the pickup.',
            ),
            _List(
              query: bookedQuery,
              empty: 'No booked trips waiting to start.',
            ),
          ],
        ),
      ),
    );
  }
}

class _List extends ConsumerWidget {
  const _List({required this.query, required this.empty, this.assign = false});

  final RequestQuery query;
  final String empty;
  final bool assign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    TripRow row(RequestDto r) => TripRow(
      request: r,
      showRequester: true,
      showStatus: false,
      onTap: () => context.push(
        assign && !hasLapsed(r)
            ? '/requests/${r.id}/assign'
            : '/requests/${r.id}',
      ),
      trailing: Icon(Icons.chevron_right, color: context.tokens.route),
    );
    return ref
        .watch(requestsProvider(query))
        .when(
          skipLoadingOnReload: true,
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => EmptyState(
            icon: Icons.cloud_off_outlined,
            message: errorMessage(e),
            action: OutlinedButton(
              onPressed: () => ref.invalidate(requestsProvider),
              child: const Text('Try again'),
            ),
          ),
          data: (list) {
            final trips = sortTrips(list);
            return RefreshIndicator(
              onRefresh: () => ref.refresh(requestsProvider(query).future),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: [
                  if (trips.upcoming.isEmpty)
                    EmptyNote(empty)
                  else
                    TripBoard(children: [...trips.upcoming.map(row)]),
                  if (trips.lapsed.isNotEmpty) ...[
                    SectionTitle(
                      'Pickup time has passed',
                      count: trips.lapsed.length,
                      note: 'These never started. Open one to cancel it.',
                    ),
                    TripBoard(children: [...trips.lapsed.map(row)]),
                  ],
                ],
              ),
            );
          },
        );
  }
}
