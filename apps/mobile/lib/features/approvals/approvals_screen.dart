import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:prismgo_api/prismgo_api.dart';

import '../../core/api.dart';
import '../../shared/trip.dart';
import '../../shared/widgets.dart';
import '../requests/requests_providers.dart';
import 'approval_card.dart';

class ApprovalsScreen extends ConsumerWidget {
  const ApprovalsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pending = ref.watch(requestsProvider(pendingApprovalsQuery));
    final all = ref.watch(requestsProvider(approvalsListQuery));
    final recent = (all.value ?? [])
        .where((r) => r.status != RequestStatus.pendingApproval)
        .take(20)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Approvals')),
      body: pending.when(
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
            onRefresh: () async {
              ref.invalidate(requestsProvider);
              await ref.read(requestsProvider(pendingApprovalsQuery).future);
            },
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 32),
              children: [
                SectionTitle('Waiting for you', count: trips.upcoming.length),
                if (trips.upcoming.isEmpty)
                  const EmptyNote(
                    "You're all caught up. New requests appear here on their own.",
                  ),
                for (final r in trips.upcoming)
                  ApprovalCard(key: ValueKey(r.id), request: r),
                if (trips.lapsed.isNotEmpty) ...[
                  SectionTitle(
                    'Pickup time has passed',
                    count: trips.lapsed.length,
                  ),
                  for (final r in trips.lapsed)
                    ApprovalCard(key: ValueKey(r.id), request: r),
                ],
                if (recent.isNotEmpty) ...[
                  const SectionTitle('Already decided'),
                  TripBoard(
                    children: [
                      for (final r in recent)
                        TripRow(
                          request: r,
                          showRequester: true,
                          onTap: () => context.push('/requests/${r.id}'),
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
