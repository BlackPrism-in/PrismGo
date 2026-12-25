import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// What the phone says about PrismGo's notifications.
@immutable
class AlertsStatus {
  const AlertsStatus({required this.allowed, required this.extraSwitches});

  /// Neither the app nor its "Trip updates" channel is blocked.
  final bool allowed;

  /// Xiaomi phones add switches for the banner and the lock screen. They start off,
  /// and an app can neither read nor change them, so we have to ask the person.
  final bool extraSwitches;
}

/// The Android side (MainActivity.kt).
class AlertsDevice {
  const AlertsDevice();

  static const _channel = MethodChannel('prismgo/alerts');

  /// Null where there's nothing to set up (iOS for now, and tests).
  Future<AlertsStatus?> status() async {
    try {
      final s = await _channel.invokeMapMethod<String, bool>('status');
      if (s == null) return null;
      return AlertsStatus(
        allowed: s['allowed'] ?? true,
        extraSwitches: s['extraSwitches'] ?? false,
      );
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// Asks for permission, or opens the settings when Android won't ask again.
  Future<void> ask() => _channel.invokeMethod('ask');

  Future<void> openSettings() => _channel.invokeMethod('openSettings');

  /// Shows a sample alert from the phone itself; nothing is sent to anyone.
  Future<void> sendTest() => _channel.invokeMethod('sendTest');
}

final alertsDeviceProvider = Provider((_) => const AlertsDevice());

/// How the set-up step ended: they saw the test alert, or left it for later.
enum AlertsChoice { confirmed, later }

@immutable
class Alerts {
  const Alerts({this.status, this.choice});

  final AlertsStatus? status;
  final AlertsChoice? choice;

  /// The set-up step comes before everything else, once per phone.
  bool get needsSetup => status != null && choice == null;

  /// Today keeps reminding people while alerts may not reach them.
  bool get needsReminder =>
      status != null &&
      choice != null &&
      (!status!.allowed || choice != AlertsChoice.confirmed);
}

const _storage = FlutterSecureStorage();
const _choiceKey = 'alerts_setup';

/// Read before the first frame, so Today never flashes before the set-up step.
Future<Alerts> loadAlerts([AlertsDevice device = const AlertsDevice()]) async {
  final status = await device.status();
  String? choice;
  try {
    choice = await _storage.read(key: _choiceKey);
  } catch (_) {
    // Unreadable: ask again.
  }
  return Alerts(
    status: status,
    choice: AlertsChoice.values.asNameMap()[choice],
  );
}

/// What [loadAlerts] found when the app started; set in main().
final savedAlertsProvider = Provider((_) => const Alerts());

final alertsProvider = NotifierProvider<AlertsController, Alerts>(
  AlertsController.new,
);

class AlertsController extends Notifier<Alerts> {
  @override
  Alerts build() {
    final saved = ref.watch(savedAlertsProvider);
    if (saved.status != null) {
      // The switches are in the phone's settings, so look again after a visit there.
      final listener = AppLifecycleListener(onResume: refresh);
      ref.onDispose(listener.dispose);
    }
    return saved;
  }

  Future<void> refresh() async {
    final status = await ref.read(alertsDeviceProvider).status();
    if (status != null) state = Alerts(status: status, choice: state.choice);
  }

  Future<void> finish(AlertsChoice choice) async {
    state = Alerts(status: state.status, choice: choice);
    try {
      await _storage.write(key: _choiceKey, value: choice.name);
    } catch (_) {
      // Not saved: they'll be asked again next time.
    }
  }
}
