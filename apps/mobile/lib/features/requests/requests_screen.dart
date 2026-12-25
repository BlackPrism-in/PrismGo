import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/api.dart';
import '../../shared/trip.dart';
import '../../shared/widgets.dart';
import 'requests_providers.dart';

class RequestsScreen extends ConsumerWidget {
  const RequestsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final async = ref.watch(requestsProvider(myRequestsQuery));
    return Scaffold(
      appBar: AppBar(title: const Text('My trips')),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Tokens.action,
        foregroundColor: Tokens.onAction,
        shape: const RoundedRectangleBorder(borderRadius: radiusControl),
        onPressed: () => context.push('/requests/new'),
        icon: const Icon(Icons.add),
        label: const Text('Request a vehicle'),
      ),
      body: async.when(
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
            onRefresh: () =>
                ref.refresh(requestsProvider(myRequestsQuery).future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 104),
              children: [
                const SectionTitle('Coming up'),
                if (trips.upcoming.isEmpty)
                  const EmptyNote(
                    'Nothing booked. Request a vehicle and it shows here.',
                  )
                else
                  TripBoard(
                    children: [
                      for (final r in trips.upcoming)
                        TripRow(
                          request: r,
                          onTap: () => context.push('/requests/${r.id}'),
                        ),
                    ],
                  ),
                if (trips.lapsed.isNotEmpty) ...[
                  const SectionTitle(
                    "Didn't run",
                    note:
                        'The pickup time passed before these started. '
                        'Open one to cancel it.',
                  ),
                  TripBoard(
                    children: [
                      for (final r in trips.lapsed)
                        TripRow(
                          request: r,
                          showStatus: false,
                          onTap: () => context.push('/requests/${r.id}'),
                        ),
                    ],
                  ),
                ],
                if (trips.past.isNotEmpty) ...[
                  const SectionTitle('Past'),
                  TripBoard(
                    children: [
                      for (final r in trips.past)
                        TripRow(
                          request: r,
                          onTap: () => context.push('/requests/${r.id}'),
                          trailing: IconButton(
                            tooltip: 'Request again',
                            color: context.tokens.route,
                            icon: const Icon(Icons.replay),
                            onPressed: () =>
                                context.push('/requests/new?again=${r.id}'),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
