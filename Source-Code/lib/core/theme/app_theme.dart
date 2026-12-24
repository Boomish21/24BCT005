import 'package:material_ui/material_ui.dart';

/// Brand and semantic colors that sit on top of the Material 3 [ColorScheme].
///
/// The scheme itself carries the blue brand palette plus teal (money
/// received) and amber (money outstanding). [AppPalette] adds the few surface
/// tokens the dashboard needs for its cards.
@immutable
class AppPalette extends ThemeExtension<AppPalette> {
  const AppPalette({
    required this.pageBackground,
    required this.card,
    required this.cardBorder,
    required this.cardShadow,
  });

  final Color pageBackground;
  final Color card;
  final Color cardBorder;
  final Color cardShadow;

  static const light = AppPalette(
    pageBackground: Color(0xFFF3F6FC),
    card: Colors.white,
    cardBorder: Color(0xFFDDE6F3),
    cardShadow: Color(0x0F1A3A7A),
  );

  static const dark = AppPalette(
    pageBackground: Color(0xFF0A1322),
    card: Color(0xFF132036),
    cardBorder: Color(0xFF22344F),
    cardShadow: Color(0x40000000),
  );

  @override
  AppPalette copyWith({
    Color? pageBackground,
    Color? card,
    Color? cardBorder,
    Color? cardShadow,
  }) {
    return AppPalette(
      pageBackground: pageBackground ?? this.pageBackground,
      card: card ?? this.card,
      cardBorder: cardBorder ?? this.cardBorder,
      cardShadow: cardShadow ?? this.cardShadow,
    );
  }

  @override
  AppPalette lerp(AppPalette? other, double t) {
    if (other == null || identical(this, other)) return this;
    return AppPalette(
      pageBackground: Color.lerp(pageBackground, other.pageBackground, t)!,
      card: Color.lerp(card, other.card, t)!,
      cardBorder: Color.lerp(cardBorder, other.cardBorder, t)!,
      cardShadow: Color.lerp(cardShadow, other.cardShadow, t)!,
    );
  }
}

/// Convenient access to the theme pieces used across the app.
extension AppThemeContext on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;

  TextTheme get textStyles => Theme.of(this).textTheme;

  AppPalette get palette =>
      Theme.of(this).extension<AppPalette>() ?? AppPalette.light;
}

/// Material 3 theme for Notifyloop: professional blue, teal for received
/// payments and amber for outstanding balances.
abstract final class AppTheme {
  static const Color brandBlue = Color(0xFF1A56DB);

  static final ColorScheme _lightScheme =
      ColorScheme.fromSeed(seedColor: brandBlue).copyWith(
        primary: brandBlue,
        onPrimary: Colors.white,
        primaryContainer: const Color(0xFFDCE7FF),
        onPrimaryContainer: const Color(0xFF0A2B6E),
        secondary: const Color(0xFF0F766E),
        onSecondary: Colors.white,
        secondaryContainer: const Color(0xFFCFF3EB),
        onSecondaryContainer: const Color(0xFF064E47),
        tertiary: const Color(0xFFB45309),
        onTertiary: Colors.white,
        tertiaryContainer: const Color(0xFFFFEBC7),
        onTertiaryContainer: const Color(0xFF6B3400),
        surface: const Color(0xFFF7F9FE),
        onSurface: const Color(0xFF101B2D),
        onSurfaceVariant: const Color(0xFF4A5A72),
        surfaceContainerLowest: Colors.white,
        surfaceContainerLow: const Color(0xFFF1F5FC),
        surfaceContainer: const Color(0xFFEBF1FA),
        surfaceContainerHigh: const Color(0xFFE5EDF9),
        surfaceContainerHighest: const Color(0xFFDFE8F6),
        outline: const Color(0xFF7A8AA3),
        outlineVariant: const Color(0xFFD3DEED),
      );

  static final ColorScheme _darkScheme =
      ColorScheme.fromSeed(
        seedColor: brandBlue,
        brightness: Brightness.dark,
      ).copyWith(
        primary: const Color(0xFF9FBBFF),
        onPrimary: const Color(0xFF0A2F70),
        primaryContainer: const Color(0xFF1D4592),
        onPrimaryContainer: const Color(0xFFDCE7FF),
        secondary: const Color(0xFF6FD9C9),
        onSecondary: const Color(0xFF00382F),
        secondaryContainer: const Color(0xFF0B4F48),
        onSecondaryContainer: const Color(0xFFB8F3E8),
        tertiary: const Color(0xFFF5BC6B),
        onTertiary: const Color(0xFF4A2A00),
        tertiaryContainer: const Color(0xFF5C3A08),
        onTertiaryContainer: const Color(0xFFFFE2B8),
        surface: const Color(0xFF0F1A2C),
        onSurface: const Color(0xFFE6EDF8),
        onSurfaceVariant: const Color(0xFFA7B7CE),
        surfaceContainerLowest: const Color(0xFF0B1524),
        surfaceContainerLow: const Color(0xFF17273F),
        surfaceContainer: const Color(0xFF1C2E4A),
        surfaceContainerHigh: const Color(0xFF223552),
        surfaceContainerHighest: const Color(0xFF2A3F5E),
        outline: const Color(0xFF7E90AA),
        outlineVariant: const Color(0xFF2B3D57),
      );

  static ThemeData light() => _build(_lightScheme, AppPalette.light);

  static ThemeData dark() => _build(_darkScheme, AppPalette.dark);

  static ThemeData _build(ColorScheme scheme, AppPalette palette) {
    final base = ThemeData(
      useMaterial3: true,
      brightness: scheme.brightness,
      colorScheme: scheme,
      scaffoldBackgroundColor: palette.pageBackground,
      extensions: [palette],
    );
    final textTheme = base.textTheme;

    return base.copyWith(
      appBarTheme: AppBarThemeData(
        backgroundColor: palette.pageBackground,
        foregroundColor: scheme.onSurface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.6,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(0, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          minimumSize: const Size(0, 44),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: palette.card,
        surfaceTintColor: Colors.transparent,
        elevation: 6,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        iconColor: scheme.error,
        titleTextStyle: textTheme.titleLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w800,
          letterSpacing: -0.3,
        ),
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onSurfaceVariant,
          height: 1.45,
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: palette.card,
        surfaceTintColor: Colors.transparent,
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        textStyle: textTheme.labelLarge?.copyWith(
          color: scheme.onSurface,
          fontWeight: FontWeight.w600,
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: scheme.inverseSurface,
        contentTextStyle: textTheme.bodyMedium?.copyWith(
          color: scheme.onInverseSurface,
        ),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(color: scheme.primary),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: palette.card,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        indicatorColor: scheme.primaryContainer,
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected
                ? scheme.onPrimaryContainer
                : scheme.onSurfaceVariant,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final selected = states.contains(WidgetState.selected);
          return textTheme.labelMedium?.copyWith(
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
            fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
          );
        }),
      ),
    );
  }
}
