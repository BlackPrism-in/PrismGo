import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme.dart';
import '../../core/alerts.dart';
import '../../shared/widgets.dart';
import '../auth/session_controller.dart';
import '../auth/sign_scaffold.dart';
import '../requests/requests_providers.dart';

/// Comes before Today the first time, and from the reminder on Today after that:
/// allow alerts, turn on the phone's own switches, then prove it with a test.
class AlertsSetupScreen extends ConsumerStatefulWidget {
  const AlertsSetupScreen({super.key});

  @override
  ConsumerState<AlertsSetupScreen> createState() => _AlertsSetupScreenState();
}

class _AlertsSetupScreenState extends ConsumerState<AlertsSetupScreen> {
  bool _openedSettings = false;
  bool _tested = false;

  /// They had a go and it didn't work, so they may move on.
  bool _tried = false;

  AlertsDevice get _device => ref.read(alertsDeviceProvider);

  Future<void> _allow() async {
    await _run(_device.ask);
    await ref.read(alertsProvider.notifier).refresh();
    if (mounted) setState(() => _tried = true);
  }

  Future<void> _settings() async {
    await _run(_device.openSettings);
    if (mounted) {
      setState(() {
        _openedSettings = true;
        _tested = false;
      });
    }
  }

  Future<void> _test() async {
    await _run(_device.sendTest);
    if (mounted) setState(() => _tested = true);
  }

  /// A phone that can't do this must not trap anyone on this screen.
  Future<void> _run(Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('Alerts set-up: $e');
      if (mounted) setState(() => _tried = true);
    }
  }

  Future<void> _finish(AlertsChoice choice) async {
    final router = GoRouter.of(context);
    await ref.read(alertsProvider.notifier).finish(choice);
    router.canPop() ? router.pop() : router.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final me = ref.watch(sessionControllerProvider).value;
    final status = ref.watch(alertsProvider).status;
    final allowed = status?.allowed ?? false;
    final extra = status?.extraSwitches ?? false;
    final why = isHod(me)
        ? 'Know the moment someone needs a vehicle.'
        : isTransport(me)
        ? 'Know the moment a trip needs a vehicle.'
        : 'Know the moment your trip is approved.';

    return SignScaffold(
      headline: 'Turn on alerts',
      children: [
        Text(why, style: context.text.headlineSmall),
        const SizedBox(height: 16),
        ...switch ((allowed, extra && !_openedSettings, _tested)) {
          (false, _, _) => _allowStep(),
          (_, _, true) => _answerStep(),
          (_, true, _) => _switchesStep(),
          _ => _testStep(extra),
        },
        if (_tried) ...[
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => _finish(AlertsChoice.later),
            child: const Text('Do this later'),
          ),
        ],
      ],
    );
  }

  Widget _say(String text) =>
      Text(text, style: TextStyle(color: context.tokens.fg2));

  List<Widget> _allowStep() => [
    _say('PrismGo needs your permission to show notifications.'),
    if (_tried) ...[
      const SizedBox(height: 16),
      const Notice(
        'Notifications are still blocked for PrismGo on this phone.',
        bad: true,
      ),
    ],
    const SizedBox(height: 24),
    FilledButton(onPressed: _allow, child: const Text('Allow alerts')),
  ];

  List<Widget> _switchesStep() => [
    if (_tried) ...[
      const Notice('Check these switches, then try another test alert.'),
      const SizedBox(height: 16),
    ],
    _say('This phone has its own switches for PrismGo. In settings:'),
    const SizedBox(height: 12),
    const _Step(1, 'Turn on Floating notifications'),
    const _Step(2, 'Turn on Vibration'),
    const _Step(3, 'Under On the Lock screen, choose to show notifications'),
    const SizedBox(height: 4),
    _say('Then come back here. The names can differ a little.'),
    const SizedBox(height: 24),
    FilledButton(onPressed: _settings, child: const Text('Open settings')),
  ];

  List<Widget> _testStep(bool extra) => [
    if (_tried) ...[
      const Notice("Alerts are allowed. Check the phone isn't on silent."),
      const SizedBox(height: 16),
    ],
    _say("Let's check they reach you. Watch the top of your screen."),
    const SizedBox(height: 24),
    FilledButton(onPressed: _test, child: const Text('Send a test alert')),
    const SizedBox(height: 8),
    TextButton(
      onPressed: _settings,
      child: Text(extra ? 'Open settings again' : 'Open settings'),
    ),
  ];

  List<Widget> _answerStep() => [
    _say('Did a test alert appear at the top of your screen?'),
    const SizedBox(height: 24),
    FilledButton(
      onPressed: () => _finish(AlertsChoice.confirmed),
      child: const Text('Yes, I saw it'),
    ),
    const SizedBox(height: 12),
    OutlinedButton(
      onPressed: () => setState(() {
        _tested = false;
        _openedSettings = false;
        _tried = true;
      }),
      child: const Text("No, I didn't"),
    ),
  ];
}

class _Step extends StatelessWidget {
  const _Step(this.number, this.text);

  final int number;
  final String text;

  @override
  Widget build(BuildContext context) {
    final t = context.tokens;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: t.routeSoft,
            child: Text(
              '$number',
              textScaler: TextScaler.noScaling,
              style: TextStyle(color: t.route, fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 3),
              child: Text(text),
            ),
          ),
        ],
      ),
    );
  }
}
