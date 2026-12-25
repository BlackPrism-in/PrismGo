import 'package:flutter_test/flutter_test.dart';
import 'package:prismgo/core/push_registration.dart';

void main() {
  test('keeps trying until the phone and the server both accept', () async {
    var asked = 0;
    final saved = <String>[];
    final push = PushRegistration(
      delays: const [Duration(milliseconds: 1)],
      getToken: () async {
        asked++;
        if (asked == 1) throw Exception('FCM Registration failed!');
        return 'token-a';
      },
      save: (token) async {
        if (asked == 2) throw Exception('offline');
        saved.add(token);
      },
    );
    await push.attempt();
    expect(saved, isEmpty);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(saved, ['token-a']);
    expect(asked, 3);

    // Registered: coming back to the app doesn't send it again.
    await push.attempt();
    expect(saved, ['token-a']);
    push.dispose();
  });

  test('saves a changed token, and only once', () async {
    var token = 'token-a';
    final saved = <String>[];
    final push = PushRegistration(
      getToken: () async => token,
      save: (t) async => saved.add(t),
    );
    await push.attempt();
    await push.tokenChanged('token-a');
    expect(saved, ['token-a']);
    token = 'token-b';
    await push.tokenChanged('token-b');
    expect(saved, ['token-a', 'token-b']);
    push.dispose();
  });

  test('stops after logout', () async {
    var asked = 0;
    final push = PushRegistration(
      delays: const [Duration(milliseconds: 1)],
      getToken: () async {
        asked++;
        throw Exception('FCM Registration failed!');
      },
      save: (_) async {},
    );
    await push.attempt();
    push.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(asked, 1);
  });
}
