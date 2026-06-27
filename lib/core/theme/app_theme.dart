import 'package:flutter/material.dart';

import '../settings/app_settings.dart';

class AppTheme {
  static const _defaultSeed = Color(0xFF7C4DFF);

  static ThemeData light({
    FontSettings? fonts,
    bool amoled = false,
    Color? seedColor,
    ColorScheme? dynamicScheme,
  }) {
    final colorScheme = dynamicScheme ??
        ColorScheme.fromSeed(
          seedColor: seedColor ?? _defaultSeed,
          brightness: Brightness.light,
        );
    return _buildTheme(colorScheme, fonts: fonts, amoled: amoled);
  }

  static ThemeData dark({
    FontSettings? fonts,
    bool amoled = false,
    Color? seedColor,
    ColorScheme? dynamicScheme,
  }) {
    final colorScheme = dynamicScheme ??
        ColorScheme.fromSeed(
          seedColor: seedColor ?? _defaultSeed,
          brightness: Brightness.dark,
        );
    return _buildTheme(colorScheme, fonts: fonts, amoled: amoled);
  }

  static ThemeData _buildTheme(
    ColorScheme colorScheme, {
    FontSettings? fonts,
    bool amoled = false,
  }) {
    final f = fonts ?? const FontSettings();

    return ThemeData(
      useMaterial3: true,
      colorScheme: colorScheme,
      fontFamily: f.body,
      scaffoldBackgroundColor: amoled && colorScheme.brightness == Brightness.dark
          ? Colors.black
          : null,
      appBarTheme: AppBarTheme(
        centerTitle: true,
        elevation: 0,
        scrolledUnderElevation: 1,
        backgroundColor: amoled && colorScheme.brightness == Brightness.dark
            ? Colors.black
            : colorScheme.surface,
        foregroundColor: colorScheme.onSurface,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        color: amoled && colorScheme.brightness == Brightness.dark
            ? const Color(0xFF1A1A1A)
            : colorScheme.surfaceContainerLow,
      ),
      navigationBarTheme: NavigationBarThemeData(
        elevation: 2,
        indicatorColor: colorScheme.secondaryContainer,
        backgroundColor: amoled && colorScheme.brightness == Brightness.dark
            ? Colors.black
            : colorScheme.surfaceContainer,
      ),
      floatingActionButtonTheme: FloatingActionButtonThemeData(
        backgroundColor: colorScheme.primaryContainer,
        foregroundColor: colorScheme.onPrimaryContainer,
        elevation: 2,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
      ),
      checkboxTheme: CheckboxThemeData(
        fillColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) {
            return colorScheme.primary;
          }
          return colorScheme.outline;
        }),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(4),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: amoled && colorScheme.brightness == Brightness.dark
            ? const Color(0xFF2A2A2A)
            : colorScheme.surfaceContainerHighest,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      textTheme: TextTheme(
        displayLarge: TextStyle(fontFamily: f.heading1),
        displayMedium: TextStyle(fontFamily: f.heading1),
        displaySmall: TextStyle(fontFamily: f.heading1),
        headlineLarge: TextStyle(fontFamily: f.heading1),
        headlineMedium: TextStyle(fontFamily: f.heading2),
        headlineSmall: TextStyle(fontFamily: f.heading2),
        titleLarge: TextStyle(fontFamily: f.heading2),
        titleMedium: TextStyle(fontFamily: f.heading2),
        titleSmall: TextStyle(fontFamily: f.body),
        bodyLarge: TextStyle(fontFamily: f.body),
        bodyMedium: TextStyle(fontFamily: f.body),
        bodySmall: TextStyle(fontFamily: f.body),
        labelLarge: TextStyle(fontFamily: f.body),
        labelMedium: TextStyle(fontFamily: f.body),
        labelSmall: TextStyle(fontFamily: f.body),
      ),
    );
  }
}
