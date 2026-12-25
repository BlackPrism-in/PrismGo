import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:prismgo_api/prismgo_api.dart';

import '../../app/theme.dart';
import '../../core/api.dart';
import '../../shared/format.dart';
import '../../shared/trip.dart';
import '../../shared/widgets.dart';
import '../requests/decision_sheet.dart';
import '../requests/requests_providers.dart';

/// Everything an HOD needs to decide, and the decision itself, in the list.
class ApprovalCard extends ConsumerStatefulWidget {
  const ApprovalCard({super.key, required this.request});

  final RequestDto request;

  @override
  ConsumerState<ApprovalCard> createState() => _ApprovalCardState();
}

class _ApprovalCardState extends ConsumerState<ApprovalCard> {
  bool _busy = false;

  Future<void> _approve() async {
    final r = widget.request;
    // The card leaves the list once approved, so keep hold of the messenger.
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    String message;
    try {
      await ref.read(requestActionsProvider).approve(r.id, null);
      message = "Approved ${r.requester.name}'s trip";
    } catch (e) {
      message = errorMessage(e);
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;
    final back = r.returnAt;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Panel(
        padding: EdgeInsets.zero,
        child: InkWell(
          onTap: () => context.push('/requests/${r.id}'),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.requester.name,
                            style: context.text.titleMedium,
                          ),
                          Text(r.purpose),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Text(
                          formatTime(r.startAt),
                          style: context.text.titleMedium,
                        ),
                        Text(
                          formatDay(r.startAt),
                          style: context.text.bodySmall,
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                RouteLine(pickup: r.pickup, drop: r.drop),
                const SizedBox(height: 12),
                Text(
                  '${people(r.passengers)}, '
                  '${back == null
                      ? 'one way'
                      : formatDay(back) == formatDay(r.startAt)
                      ? 'back by ${formatTime(back)}'
                      : 'back by ${formatTime(back)} on ${formatDay(back)}'}',
                  style: context.text.bodySmall,
                ),
                if (r.notes != null) Text(r.notes!),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: _busy ? null : _approve,
                        child: Text(_busy ? 'Approving…' : 'Approve'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _busy
                            ? null
                            : () => showDecisionSheet(
                                context,
                                r,
                                Decision.reject,
                              ),
                        child: const Text('Decline'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
