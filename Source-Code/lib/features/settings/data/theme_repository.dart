// ignore_for_file: prefer_initializing_formals
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persistence boundary for the user's selected [ThemeMode].
abstract interface class ThemeRepository {
  Future<ThemeMode> loadThemeMode();

  Future<void> saveThemeMode(ThemeMode mode);
}

/// Converts [ThemeMode] values to and from stable storage strings.
String themeModeToStorage(ThemeMode mode) => switch (mode) {
  ThemeMode.system => 'system',
  ThemeMode.light => 'light',
  ThemeMode.dark => 'dark',
};

/// Restores a [ThemeMode] from storage, defaulting to [ThemeMode.system].
ThemeMode themeModeFromStorage(String? value) => switch (value) {
  'light' => ThemeMode.light,
  'dark' => ThemeMode.dark,
  _ => ThemeMode.system,
};

/// In-memory [ThemeRepository] used for tests and defaults.
class InMemoryThemeRepository implements ThemeRepository {
  InMemoryThemeRepository({ThemeMode initialMode = ThemeMode.system})
    : _mode = initialMode;

  ThemeMode _mode;

  @override
  Future<ThemeMode> loadThemeMode() async => _mode;

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    _mode = mode;
  }
}

/// Local [ThemeRepository] backed by [SharedPreferences].
class LocalThemeRepository implements ThemeRepository {
  LocalThemeRepository({required SharedPreferences preferences})
    : _preferences = preferences;

  static const themeModeKey = 'notifyloop.theme_mode.v1';

  final SharedPreferences _preferences;

  static Future<LocalThemeRepository> open() async {
    final preferences = await SharedPreferences.getInstance();
    return LocalThemeRepository(preferences: preferences);
  }

  @override
  Future<ThemeMode> loadThemeMode() async {
    return themeModeFromStorage(_preferences.getString(themeModeKey));
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    await _preferences.setString(themeModeKey, themeModeToStorage(mode));
  }
}
