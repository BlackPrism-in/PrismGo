import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prismgo_api/prismgo_api.dart';

import '../../app/theme.dart';
import '../../core/phone.dart';
import '../auth/session_controller.dart';

const _roleLabels = {
  Role.requester: 'Requester',
  Role.hod: 'HOD',
  Role.transportManager: 'Transport manager',
  Role.superAdmin: 'Super admin',
};

/// Who is logged in, and the way out.
void showAccountSheet(BuildContext context, WidgetRef ref, MeDto me) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    builder: (sheet) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(me.name, style: sheet.text.titleLarge),
            Text(formatIndianMobile(me.phone)),
            Text(
              me.roles.map((r) => _roleLabels[r]).join(', '),
              style: sheet.text.bodySmall,
            ),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () {
                Navigator.of(sheet).pop();
                ref.read(sessionControllerProvider.notifier).logout();
              },
              child: const Text('Log out'),
            ),
          ],
        ),
      ),
    ),
  );
}
