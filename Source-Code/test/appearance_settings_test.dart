import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:notifyloop/app.dart';
import 'package:notifyloop/features/dashboard/data/booking_repository.dart';
import 'package:notifyloop/features/dashboard/presentation/dashboard_screen.dart';
import 'package:notifyloop/features/settings/application/theme_controller.dart';
import 'package:notifyloop/features/settings/data/theme_repository.dart';
import 'package:notifyloop/features/settings/presentation/settings_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Theme persistence', () {
    test('defaults to System when unset or unknown', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalThemeRepository(preferences: prefs);
      expect(await repo.loadThemeMode(), ThemeMode.system);

      await prefs.setString(LocalThemeRepository.themeModeKey, 'unknown');
      expect(await repo.loadThemeMode(), ThemeMode.system);
    });

    test('persists System, Light and Dark locally across instances', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalThemeRepository(preferences: prefs);

      for (final mode in ThemeMode.values) {
        await repo.saveThemeMode(mode);
        final reopened = LocalThemeRepository(preferences: prefs);
        expect(await reopened.loadThemeMode(), mode);
      }
    });

    test('ThemeController loads and persists theme changes', () async {
      SharedPreferences.setMockInitialValues({
        LocalThemeRepository.themeModeKey: 'dark',
      });
      final prefs = await SharedPreferences.getInstance();
      final repo = LocalThemeRepository(preferences: prefs);
      final controller = await ThemeController.load(repo);

      expect(controller.themeMode, ThemeMode.dark);

      await controller.setThemeMode(ThemeMode.light);
      expect(controller.themeMode, ThemeMode.light);
      expect(await repo.loadThemeMode(), ThemeMode.light);

      final restarted = await ThemeController.load(
        LocalThemeRepository(preferences: prefs),
      );
      expect(restarted.themeMode, ThemeMode.light);
    });
  });

  group('Appearance Settings UI', () {
    testWidgets('opens settings, switches themes and persists across restart', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final themeRepo = LocalThemeRepository(preferences: prefs);
      final controller = await ThemeController.load(themeRepo);
      final bookingRepo = InMemoryBookingRepository();

      await tester.pumpWidget(
        NotifyloopApp(repository: bookingRepo, themeController: controller),
      );
      await tester.pumpAndSettle();

      // Starts at System.
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.system,
      );

      // Open Settings via dashboard settings button.
      await tester.tap(find.byKey(DashboardScreen.settingsButtonKey));
      await tester.pumpAndSettle();
      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(find.text('System'), findsOneWidget);
      expect(find.text('Light'), findsOneWidget);
      expect(find.text('Dark'), findsOneWidget);

      // Select Dark.
      await tester.tap(find.byKey(SettingsScreen.darkOptionKey));
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
      expect(await themeRepo.loadThemeMode(), ThemeMode.dark);

      // Select Light.
      await tester.tap(find.byKey(SettingsScreen.lightOptionKey));
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.light,
      );
      expect(await themeRepo.loadThemeMode(), ThemeMode.light);

      // Select System.
      await tester.tap(find.byKey(SettingsScreen.systemOptionKey));
      await tester.pumpAndSettle();
      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.system,
      );
      expect(await themeRepo.loadThemeMode(), ThemeMode.system);

      // Save Dark and simulate an app restart.
      await tester.tap(find.byKey(SettingsScreen.darkOptionKey));
      await tester.pumpAndSettle();

      final restartedController = await ThemeController.load(
        LocalThemeRepository(preferences: prefs),
      );
      await tester.pumpWidget(
        NotifyloopApp(
          repository: bookingRepo,
          themeController: restartedController,
        ),
      );
      await tester.pumpAndSettle();

      expect(
        tester.widget<MaterialApp>(find.byType(MaterialApp)).themeMode,
        ThemeMode.dark,
      );
    });

    testWidgets('settings screen fits narrow phones without overflow', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final controller = ThemeController(repository: InMemoryThemeRepository());
      await tester.pumpWidget(
        NotifyloopApp(
          repository: InMemoryBookingRepository(),
          themeController: controller,
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(DashboardScreen.settingsButtonKey));
      await tester.pumpAndSettle();

      expect(find.byType(SettingsScreen), findsOneWidget);
      expect(find.text('Appearance'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
