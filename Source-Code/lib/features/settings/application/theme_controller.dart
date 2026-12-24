// ignore_for_file: prefer_initializing_formals
import 'package:material_ui/material_ui.dart';

import '../data/theme_repository.dart';

/// Holds the active [ThemeMode] and persists changes through a
/// [ThemeRepository].
class ThemeController extends ChangeNotifier {
  ThemeController({
    ThemeRepository? repository,
    ThemeMode initialMode = ThemeMode.system,
  }) : _repository = repository,
       _themeMode = initialMode;

  final ThemeRepository? _repository;
  ThemeMode _themeMode;

  ThemeMode get themeMode => _themeMode;

  /// Creates a controller preloaded with the persisted theme preference.
  static Future<ThemeController> load(ThemeRepository repository) async {
    final saved = await repository.loadThemeMode();
    return ThemeController(repository: repository, initialMode: saved);
  }

  /// Updates the active theme immediately and saves it locally.
  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners();
    await _repository?.saveThemeMode(mode);
  }
}
