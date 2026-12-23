import 'package:flutter/material.dart';

ThemeData refineWorkspaceTheme(ThemeData base) {
  final dark = base.brightness == Brightness.dark;
  final colors = base.colorScheme.copyWith(
    surface: dark ? const Color(0xFF1D211B) : const Color(0xFFF7F5EF),
    surfaceContainerLowest: dark
        ? const Color(0xFF252B22)
        : const Color(0xFFFFFEFA),
    surfaceContainerLow: dark
        ? const Color(0xFF303B2C)
        : const Color(0xFFEBEFE7),
    onSurface: dark ? const Color(0xFFF0F0E7) : const Color(0xFF252923),
    onSurfaceVariant: dark ? const Color(0xFFBBC3B4) : const Color(0xFF62695F),
    primary: dark ? const Color(0xFFB8CFAD) : const Color(0xFF365943),
    onPrimary: dark ? const Color(0xFF1D2A17) : Colors.white,
    primaryContainer: dark ? const Color(0xFF303B2C) : const Color(0xFFEBEFE7),
    outlineVariant: dark ? const Color(0xFF40483B) : const Color(0xFFD9DCD3),
    error: dark ? const Color(0xFFE4A597) : const Color(0xFFA44438),
  );
  const type = TextStyle(
    fontFamily: 'MercadoPublicSans',
    fontSize: 13,
    fontWeight: FontWeight.w500,
  );
  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(8));
  return base.copyWith(
    colorScheme: colors,
    scaffoldBackgroundColor: colors.surface,
    textTheme: base.textTheme
        .apply(bodyColor: colors.onSurface, displayColor: colors.onSurface)
        .copyWith(
          titleMedium: TextStyle(
            fontFamily: 'MercadoPublicSans',
            fontSize: 16,
            fontWeight: FontWeight.w600,
            height: 1.35,
            letterSpacing: -.1,
            color: colors.onSurface,
          ),
          bodyMedium: TextStyle(
            fontFamily: 'MercadoPublicSans',
            fontSize: 14,
            height: 1.5,
            color: colors.onSurface,
          ),
          bodySmall: TextStyle(
            fontFamily: 'MercadoPublicSans',
            fontSize: 12,
            height: 1.5,
            color: colors.onSurfaceVariant,
          ),
        ),
    appBarTheme: base.appBarTheme.copyWith(
      backgroundColor: colors.surface,
      foregroundColor: colors.onSurface,
      titleTextStyle: TextStyle(
        fontFamily: 'MercadoNewsreader',
        fontSize: 28,
        color: colors.onSurface,
      ),
    ),
    inputDecorationTheme: base.inputDecorationTheme.copyWith(
      filled: true,
      fillColor: colors.surfaceContainerLowest,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colors.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(8),
        borderSide: BorderSide(color: colors.primary, width: 2),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 18),
        shape: shape,
        textStyle: type,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: colors.onSurface,
        minimumSize: const Size(0, 48),
        padding: const EdgeInsets.symmetric(horizontal: 16),
        side: BorderSide(color: colors.outlineVariant),
        shape: shape,
        textStyle: type,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: colors.primary,
        minimumSize: const Size(0, 48),
        textStyle: type,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: colors.onSurfaceVariant,
      ),
    ),
    chipTheme: base.chipTheme.copyWith(
      labelStyle: base.textTheme.bodySmall?.copyWith(color: colors.onSurface),
      selectedColor: colors.primaryContainer,
      backgroundColor: colors.surfaceContainerLowest,
      side: BorderSide(color: colors.outlineVariant),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    ),
  );
}
