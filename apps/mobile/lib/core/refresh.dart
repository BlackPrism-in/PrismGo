import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/notifications/notifications_providers.dart';
import '../features/requests/requests_providers.dart';
import '../features/tracking/trip_track.dart';

/// Reloads everything on screen that live updates normally keep current.
void refreshAll(Ref ref) {
  refreshRequests(ref);
  ref.invalidate(requestProvider);
  ref.invalidate(tripTrackProvider);
  ref.invalidate(notificationsProvider);
}

/// Android pauses the live connection in the background, so whatever changed
/// meanwhile is fetched when the app comes back. Watched in the shell.
final refreshOnReturnProvider = Provider.autoDispose<void>((ref) {
  final listener = AppLifecycleListener(onShow: () => refreshAll(ref));
  ref.onDispose(listener.dispose);
});
