import 'package:flutter/material.dart';

/// Control Room theme: one neutral, high-contrast Material 3 scheme.
/// An operations tool is read for hours on a phone, so the palette stays quiet and the
/// status colours are the only loud thing on screen (added with the status chips in T-03).
ThemeData controlRoomTheme(Brightness brightness) {
  final scheme = ColorScheme.fromSeed(
    seedColor: const Color(0xFF2E6F6A),
    brightness: brightness,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    visualDensity: VisualDensity.standard,
    appBarTheme: AppBarTheme(
      centerTitle: false,
      backgroundColor: scheme.surface,
      surfaceTintColor: scheme.surfaceTint,
      scrolledUnderElevation: 1,
    ),
    navigationBarTheme: NavigationBarThemeData(
      height: 68,
      labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
      backgroundColor: scheme.surfaceContainer,
    ),
    listTileTheme: const ListTileThemeData(minVerticalPadding: 10),
  );
}
