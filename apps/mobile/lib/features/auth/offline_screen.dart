import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../shared/widgets.dart';
import 'session_controller.dart';

/// Shown when the session can't be restored because the API is unreachable.
class OfflineScreen extends ConsumerWidget {
  const OfflineScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      body: EmptyState(
        icon: Icons.cloud_off_outlined,
        message: "Can't reach PrismGo right now.\nYou're still signed in.",
        action: FilledButton(
          onPressed: () => ref.invalidate(sessionControllerProvider),
          child: const Text('Try again'),
        ),
      ),
    );
  }
}
