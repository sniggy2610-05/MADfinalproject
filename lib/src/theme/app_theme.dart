import 'package:flutter/material.dart';

/// Central theme. The seed color comes from Remote Config (`focus_theme`),
/// so changing the value in the Firebase console re-themes the app live.
class AppTheme {
  static Color seedFor(String name) =>
      name == 'orange' ? Colors.orange : Colors.indigo;

  static ThemeData fromName(String name,
      {Brightness brightness = Brightness.light}) {
    final scheme = ColorScheme.fromSeed(
      seedColor: seedFor(name),
      brightness: brightness,
    );
    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      materialTapTargetSize: MaterialTapTargetSize.padded, // 48dp targets
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
      ),
      inputDecorationTheme:
          const InputDecorationTheme(border: OutlineInputBorder()),
    );
  }
}
