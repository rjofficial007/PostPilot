import 'package:material_ui/material_ui.dart';

/// The showcase's white / solid-blue system, adapted to native accessibility.
abstract final class AppTheme {
  static const seedColor = Color(0xFF1E88E5);
  static const radius = 10.0;
  static ThemeData get light => _theme(Brightness.light);
  static ThemeData get dark => _theme(Brightness.dark);

  static ThemeData _theme(Brightness brightness) {
    final light = brightness == Brightness.light;
    final scheme =
        ColorScheme.fromSeed(seedColor: seedColor, brightness: brightness)
            .copyWith(
      primary: light ? const Color(0xFF006BC4) : const Color(0xFF8CCBFF),
      onPrimary: light ? Colors.white : const Color(0xFF00345D),
      primaryContainer:
          light ? const Color(0xFFEAF5FF) : const Color(0xFF133D5D),
      onPrimaryContainer:
          light ? const Color(0xFF005494) : const Color(0xFFD0E9FF),
      surface: light ? Colors.white : const Color(0xFF111C27),
      surfaceContainerLow:
          light ? const Color(0xFFF4F7FB) : const Color(0xFF192734),
      surfaceContainerHighest:
          light ? const Color(0xFFEFF3F8) : const Color(0xFF243544),
      onSurface: light ? const Color(0xFF142236) : const Color(0xFFEAF1F8),
      onSurfaceVariant:
          light ? const Color(0xFF596B80) : const Color(0xFFB4C3D2),
      outlineVariant: light ? const Color(0xFFDCE4EF) : const Color(0xFF35485B),
    );
    final border = OutlineInputBorder(
        borderRadius: BorderRadius.circular(radius),
        borderSide: BorderSide(color: scheme.outlineVariant));
    return ThemeData(
      useMaterial3: true,
      fontFamily: 'Roboto',
      colorScheme: scheme,
      scaffoldBackgroundColor: scheme.surface,
      visualDensity: VisualDensity.standard,
      textTheme: TextTheme(
        headlineLarge: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 30,
            fontWeight: FontWeight.w800,
            letterSpacing: -.8,
            color: scheme.onSurface),
        headlineMedium: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 26,
            fontWeight: FontWeight.w800,
            letterSpacing: -.7,
            color: scheme.onSurface),
        titleLarge: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -.5,
            color: scheme.onSurface),
        titleMedium: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface),
        titleSmall: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 14,
            fontWeight: FontWeight.w700,
            color: scheme.onSurface),
        bodyLarge: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 16,
            height: 1.5,
            color: scheme.onSurface),
        bodyMedium: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 14,
            height: 1.45,
            color: scheme.onSurface),
        bodySmall: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 12,
            height: 1.4,
            color: scheme.onSurfaceVariant),
        labelLarge: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface),
        labelMedium: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: scheme.onSurface),
        labelSmall: TextStyle(
            fontFamily: 'Roboto',
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: scheme.onSurfaceVariant),
      ),
      appBarTheme: AppBarTheme(
          backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface,
          surfaceTintColor: Colors.transparent,
          centerTitle: false,
          elevation: 0,
          scrolledUnderElevation: 0,
          titleSpacing: 20,
          titleTextStyle: TextStyle(
              fontFamily: 'Roboto',
              fontSize: 22,
              fontWeight: FontWeight.w800,
              letterSpacing: -.5,
              color: scheme.onSurface)),
      cardTheme: CardThemeData(
          color: scheme.surface,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius),
              side: BorderSide(color: scheme.outlineVariant))),
      inputDecorationTheme: InputDecorationThemeData(
          filled: true,
          fillColor: scheme.surfaceContainerLow,
          contentPadding: const EdgeInsets.all(14),
          border: border,
          enabledBorder: border,
          focusedBorder: border.copyWith(
              borderSide: BorderSide(color: scheme.primary, width: 1.5))),
      filledButtonTheme: FilledButtonThemeData(
          style: FilledButton.styleFrom(
              minimumSize: const Size(48, 50),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(radius)),
              textStyle: const TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 14,
                  fontWeight: FontWeight.w700))),
      outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
              minimumSize: const Size(48, 50),
              side: BorderSide(color: scheme.outlineVariant),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(radius)),
              foregroundColor: scheme.onSurface)),
      chipTheme: ChipThemeData(
          backgroundColor: scheme.surface,
          selectedColor: scheme.primary,
          side: BorderSide(color: scheme.outlineVariant),
          shape: const StadiumBorder(),
          showCheckmark: false,
          labelStyle: const TextStyle(fontFamily: 'Roboto', fontSize: 12),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 3)),
      bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: scheme.surface,
          surfaceTintColor: Colors.transparent,
          shape: const RoundedRectangleBorder(
              borderRadius:
                  BorderRadius.vertical(top: Radius.circular(radius))),
          showDragHandle: true),
      snackBarTheme: SnackBarThemeData(
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius))),
      navigationBarTheme: NavigationBarThemeData(
          height: 68,
          elevation: 0,
          backgroundColor: scheme.surface,
          surfaceTintColor: Colors.transparent,
          indicatorColor: Colors.transparent,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow),
      dividerTheme: DividerThemeData(
          color: scheme.outlineVariant, thickness: 1, space: 1),
      dialogTheme: DialogThemeData(
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(radius)),
          backgroundColor: scheme.surface),
    );
  }
}
