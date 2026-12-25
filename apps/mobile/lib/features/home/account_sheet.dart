import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prismgo_api/prismgo_api.dart';

import '../../app/theme.dart';
import '../../core/phone.dart';
import '../../core/preferences.dart';
import '../../shared/motion.dart';
import '../auth/session_controller.dart';

const _roleLabels = {
  Role.requester: 'Requester',
  Role.hod: 'HOD',
  Role.transportManager: 'Transport manager',
  Role.superAdmin: 'Super admin',
};

const _themes = {
  ThemeMode.system: 'Auto',
  ThemeMode.light: 'Light',
  ThemeMode.dark: 'Dark',
};
const _maps = {
  MapLook.app: 'Like the app',
  MapLook.light: 'Light',
  MapLook.dark: 'Dark',
};

/// Who is logged in, how the app looks on this phone, and the way out.
void showAccountSheet(BuildContext context, WidgetRef ref, MeDto me) {
  showModalBottomSheet<void>(
    context: context,
    useRootNavigator: true,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => SafeArea(
      child: SingleChildScrollView(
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
            const _Look(),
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

/// Changes apply as they are picked, so there is nothing to save.
class _Look extends ConsumerWidget {
  const _Look();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final now = ref.watch(preferencesProvider);
    final change = ref.read(preferencesProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('App colours', style: context.text.titleSmall),
        const SizedBox(height: 8),
        Segmented(
          icons: const [
            Icons.brightness_auto_outlined,
            Icons.wb_sunny_outlined,
            Icons.nightlight_outlined,
          ],
          options: _themes.values.toList(),
          selected: _themes[now.theme],
          onSelected: (o) => change.set(
            theme: _themes.entries.firstWhere((e) => e.value == o).key,
          ),
        ),
        const SizedBox(height: 18),
        Text('Map colours', style: context.text.titleSmall),
        const SizedBox(height: 8),
        Segmented(
          options: _maps.values.toList(),
          selected: _maps[now.map],
          onSelected: (o) => change.set(
            map: _maps.entries.firstWhere((e) => e.value == o).key,
          ),
        ),
      ],
    );
  }
}
