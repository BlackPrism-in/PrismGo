import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

enum MapLook { app, light, dark }

/// How PrismGo looks on this phone. Kept on the phone, not on the account.
@immutable
class Preferences {
  const Preferences({this.theme = ThemeMode.system, this.map = MapLook.app});

  final ThemeMode theme;
  final MapLook map;

  /// Whether street maps are dark, given how the app looks right now.
  bool mapIsDark(Brightness app) => switch (map) {
    MapLook.app => app == Brightness.dark,
    MapLook.light => false,
    MapLook.dark => true,
  };
}

const _storage = FlutterSecureStorage();
const _themeKey = 'pref_theme';
const _mapKey = 'pref_map';

/// Read before the first frame, so the app never flashes the wrong colours.
Future<Preferences> loadPreferences() async {
  try {
    final theme = await _storage.read(key: _themeKey);
    final map = await _storage.read(key: _mapKey);
    return Preferences(
      theme: ThemeMode.values.asNameMap()[theme] ?? ThemeMode.system,
      map: MapLook.values.asNameMap()[map] ?? MapLook.app,
    );
  } catch (_) {
    return const Preferences();
  }
}

/// What was saved when the app started; set in main().
final savedPreferencesProvider = Provider((_) => const Preferences());

final preferencesProvider =
    NotifierProvider<PreferencesController, Preferences>(
      PreferencesController.new,
    );

class PreferencesController extends Notifier<Preferences> {
  @override
  Preferences build() => ref.watch(savedPreferencesProvider);

  Future<void> set({ThemeMode? theme, MapLook? map}) async {
    state = Preferences(theme: theme ?? state.theme, map: map ?? state.map);
    try {
      await _storage.write(key: _themeKey, value: state.theme.name);
      await _storage.write(key: _mapKey, value: state.map.name);
    } catch (_) {
      // Not saved: the choice lasts until the app closes.
    }
  }
}
