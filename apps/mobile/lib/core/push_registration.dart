import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

/// Gets this phone's push token to the server, and keeps trying until it's there.
/// Google Play services can refuse for a while, and the network can be down.
class PushRegistration {
  PushRegistration({
    required this.getToken,
    required this.save,
    this.delays = const [
      Duration(seconds: 10),
      Duration(minutes: 1),
      Duration(minutes: 5),
      Duration(minutes: 15),
    ],
  });

  final Future<String?> Function() getToken;
  final Future<void> Function(String token) save;

  /// Waits between tries; the last one repeats.
  final List<Duration> delays;

  String? _saved;
  Timer? _retry;
  int _failures = 0;
  bool _busy = false;
  bool _disposed = false;

  /// Registers now unless that's already done. Safe to call at any time.
  Future<void> attempt() async {
    if (_busy || _disposed || _saved != null) return;
    _busy = true;
    _retry?.cancel();
    try {
      final token = await getToken();
      if (token == null) throw StateError('no token yet');
      if (_disposed) return;
      await save(token);
      _saved = token;
      _failures = 0;
    } catch (e) {
      debugPrint('Push not registered, will retry: $e');
      if (_disposed) return;
      _retry = Timer(delays[min(_failures, delays.length - 1)], attempt);
      _failures++;
    } finally {
      _busy = false;
    }
  }

  /// Google replaced the token: the server needs the new one.
  Future<void> tokenChanged(String token) async {
    if (token == _saved) return;
    _saved = null;
    await attempt();
  }

  void dispose() {
    _disposed = true;
    _retry?.cancel();
  }
}
