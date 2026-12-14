import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

bool get usesIosWorkspace => defaultTargetPlatform == TargetPlatform.iOS;

ThemeData iosWorkspaceTheme(ColorScheme base) {
  final dark = base.brightness == Brightness.dark;
  final ink = dark ? const Color(0xfff5f5f7) : const Color(0xff19191b);
  final paper = dark ? const Color(0xff111113) : Colors.white;
  final group = dark ? const Color(0xff1d1d20) : const Color(0xfff3f3f6);
  final raised = dark ? const Color(0xff2b2b2e) : const Color(0xffebebee);
  final muted = dark ? const Color(0xffacacb2) : const Color(0xff626268);
  final rule = dark ? const Color(0xff39393d) : const Color(0xffdedee2);
  final blue = dark ? const Color(0xff72b4ff) : const Color(0xff0063ce);
  final scheme = base.copyWith(
    primary: blue,
    onPrimary: dark ? Colors.black : Colors.white,
    primaryContainer: raised,
    onPrimaryContainer: ink,
    secondary: muted,
    secondaryContainer: raised,
    onSecondaryContainer: ink,
    surface: paper,
    onSurface: ink,
    onSurfaceVariant: muted,
    surfaceContainerLowest: paper,
    surfaceContainerLow: group,
    surfaceContainer: group,
    surfaceContainerHigh: raised,
    surfaceContainerHighest: raised,
    surfaceTint: Colors.transparent,
    outline: muted,
    outlineVariant: rule,
    inverseSurface: ink,
    onInverseSurface: paper,
  );
  final theme = ThemeData(colorScheme: scheme, brightness: base.brightness);
  return theme.copyWith(
    scaffoldBackgroundColor: paper,
    splashFactory: NoSplash.splashFactory,
    cupertinoOverrideTheme: NoDefaultCupertinoThemeData(primaryColor: blue),
    textTheme: theme.textTheme.copyWith(
      headlineSmall: TextStyle(
        fontSize: 30,
        letterSpacing: -0.8,
        fontWeight: FontWeight.w700,
        color: ink,
      ),
      titleMedium: TextStyle(
        fontSize: 17,
        letterSpacing: -0.35,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
      bodyMedium: TextStyle(fontSize: 15, height: 1.38, color: ink),
      bodySmall: TextStyle(fontSize: 13, height: 1.32, color: muted),
    ),
    appBarTheme: AppBarThemeData(
      centerTitle: true,
      toolbarHeight: 48,
      backgroundColor: paper,
      foregroundColor: ink,
      scrolledUnderElevation: 0,
      titleTextStyle: TextStyle(
        fontSize: 17,
        fontWeight: FontWeight.w600,
        color: ink,
      ),
    ),
    dividerTheme: DividerThemeData(color: rule, thickness: 0),
    iconButtonTheme: IconButtonThemeData(
      style: IconButton.styleFrom(
        minimumSize: const Size.square(44),
        iconSize: 21,
        foregroundColor: ink,
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: ink,
        foregroundColor: paper,
        minimumSize: const Size(44, 48),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    cardTheme: CardThemeData(color: group, elevation: 0),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: paper,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    tabBarTheme: TabBarThemeData(
      labelColor: ink,
      unselectedLabelColor: muted,
      indicatorColor: blue,
      dividerColor: rule,
    ),
  );
}
