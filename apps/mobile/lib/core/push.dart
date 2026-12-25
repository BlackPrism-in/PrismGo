// The server sends with FCM HTTP v1, which targets registration tokens, so this
// keeps the (deprecated, still supported) token API rather than register()/FIDs.
// ignore_for_file: deprecated_member_use

import 'dart:async';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:prismgo_api/prismgo_api.dart';

import '../features/auth/session_controller.dart';
import 'api.dart';
import 'push_registration.dart';
import 'refresh.dart';

/// Firebase starts at launch when the app was built with google-services.json.
/// Without it (or on iOS until APNs is set up) push is simply off.
Future<bool> initPush() async {
  try {
    await Firebase.initializeApp();
    return true;
  } catch (e) {
    debugPrint('Push disabled: $e');
    return false;
  }
}

/// Set from main() with the result of [initPush]; tests leave it false.
final pushAvailableProvider = Provider<bool>((_) => false);

/// Registers this device's FCM token for the signed-in user and opens the request
/// when a notification is tapped. Watched in the shell, like the realtime socket.
final pushProvider = Provider.autoDispose.family<void, GoRouter>((ref, router) {
  if (!ref.watch(pushAvailableProvider)) return;
  final me = ref.watch(sessionControllerProvider).value;
  if (me == null) return;

  final messaging = FirebaseMessaging.instance;
  final registration = PushRegistration(
    getToken: messaging.getToken,
    save: (token) => ref
        .read(apiProvider)
        .getNotificationsApi()
        .devicesControllerRegister(
          registerDeviceDto: RegisterDeviceDto(
            token: token,
            platform: defaultTargetPlatform == TargetPlatform.iOS
                ? RegisterDeviceDtoPlatformEnum.ios
                : RegisterDeviceDtoPlatformEnum.android,
          ),
        ),
  );

  var disposed = false;
  void open(RemoteMessage m) {
    if (disposed) return;
    refreshAll(ref);
    final id = m.data['requestId'];
    if (id is String && id.isNotEmpty) router.push('/requests/$id');
  }

  // Listen first: these must work even while registration is failing.
  final subs = <StreamSubscription<Object?>>[
    messaging.onTokenRefresh.listen(registration.tokenChanged),
    // In the foreground the system shows nothing; refresh the screens instead.
    FirebaseMessaging.onMessage.listen((_) => refreshAll(ref)),
    FirebaseMessaging.onMessageOpenedApp.listen(open),
  ];
  // Coming back to the app is a good moment to try again.
  final lifecycle = AppLifecycleListener(onShow: registration.attempt);

  Future<void> start() async {
    try {
      final initial = await messaging.getInitialMessage();
      if (initial != null) open(initial);
      // On Android the "Turn on alerts" step asks (alerts_setup_screen.dart).
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await messaging.requestPermission();
      }
    } catch (e) {
      debugPrint('Push permission not settled: $e');
    }
    await registration.attempt();
  }

  unawaited(start());
  ref.onDispose(() {
    disposed = true;
    registration.dispose();
    lifecycle.dispose();
    for (final s in subs) {
      s.cancel();
    }
  });
});

/// On logout: stop this device receiving the user's notifications.
Future<void> unregisterPush(PrismgoApi api) async {
  try {
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null) return;
    await api.getNotificationsApi().devicesControllerUnregister(token: token);
    await FirebaseMessaging.instance.deleteToken();
  } catch (e) {
    debugPrint('Push token not removed: $e');
  }
}
