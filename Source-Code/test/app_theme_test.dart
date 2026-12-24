import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/core/theme/app_theme.dart';

void main() {
  test('light theme is Material 3 with the blue brand primary', () {
    final theme = AppTheme.light();

    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.light);
    expect(theme.colorScheme.primary, AppTheme.brandBlue);
    expect(theme.colorScheme.onPrimary, Colors.white);
    expect(theme.extension<AppPalette>(), AppPalette.light);
  });

  test('dark theme is Material 3 with a light blue primary', () {
    final theme = AppTheme.dark();

    expect(theme.useMaterial3, isTrue);
    expect(theme.brightness, Brightness.dark);
    expect(theme.colorScheme.primary, const Color(0xFF9FBBFF));
    expect(theme.extension<AppPalette>(), AppPalette.dark);
  });
}
