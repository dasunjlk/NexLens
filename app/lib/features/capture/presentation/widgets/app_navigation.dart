import 'package:flutter/material.dart';

import 'capture_colors.dart';

enum AppNavigationStyle { bottomBar, rail }

/// Dark Camera / History / Settings navigation for capture layouts.
class AppNavigation extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;
  final AppNavigationStyle style;
  final bool compact;
  final double? railMinWidth;

  const AppNavigation({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
    required this.style,
    this.compact = false,
    this.railMinWidth,
  });

  const AppNavigation.bottom({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
  }) : style = AppNavigationStyle.bottomBar,
       compact = false,
       railMinWidth = null;

  const AppNavigation.rail({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
    this.compact = false,
    this.railMinWidth,
  }) : style = AppNavigationStyle.rail;

  @override
  Widget build(BuildContext context) {
    if (style == AppNavigationStyle.bottomBar) {
      return Theme(
        data: Theme.of(context).copyWith(
          navigationBarTheme: NavigationBarThemeData(
            backgroundColor: CaptureColors.surface,
            indicatorColor: CaptureColors.surfaceElevated,
            labelTextStyle: WidgetStateProperty.resolveWith((states) {
              final selected = states.contains(WidgetState.selected);
              return TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                color: selected
                    ? CaptureColors.accent
                    : CaptureColors.onSurfaceMuted,
              );
            }),
          ),
        ),
        child: NavigationBar(
          selectedIndex: selectedIndex,
          onDestinationSelected: onTabSelected,
          backgroundColor: CaptureColors.surface,
          indicatorColor: CaptureColors.surfaceElevated,
          surfaceTintColor: Colors.transparent,
          labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
          destinations: const [
            NavigationDestination(
              icon: Icon(
                Icons.camera_alt_outlined,
                color: CaptureColors.onSurfaceMuted,
              ),
              selectedIcon: Icon(Icons.camera_alt, color: CaptureColors.accent),
              label: 'Camera',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.history_outlined,
                color: CaptureColors.onSurfaceMuted,
              ),
              selectedIcon: Icon(Icons.history, color: CaptureColors.accent),
              label: 'History',
            ),
            NavigationDestination(
              icon: Icon(
                Icons.settings_outlined,
                color: CaptureColors.onSurfaceMuted,
              ),
              selectedIcon: Icon(Icons.settings, color: CaptureColors.accent),
              label: 'Settings',
            ),
          ],
        ),
      );
    }

    return NavigationRail(
      selectedIndex: selectedIndex,
      onDestinationSelected: onTabSelected,
      backgroundColor: CaptureColors.surface,
      indicatorColor: CaptureColors.surfaceElevated,
      minWidth: railMinWidth ?? (compact ? 56 : 80),
      labelType: compact
          ? NavigationRailLabelType.none
          : NavigationRailLabelType.all,
      selectedIconTheme: const IconThemeData(color: CaptureColors.accent),
      unselectedIconTheme: const IconThemeData(
        color: CaptureColors.onSurfaceMuted,
      ),
      selectedLabelTextStyle: const TextStyle(
        color: CaptureColors.accent,
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      unselectedLabelTextStyle: const TextStyle(
        color: CaptureColors.onSurfaceMuted,
        fontSize: 12,
      ),
      destinations: const [
        NavigationRailDestination(
          icon: Icon(Icons.camera_alt_outlined),
          selectedIcon: Icon(Icons.camera_alt),
          label: Text('Camera'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.history_outlined),
          selectedIcon: Icon(Icons.history),
          label: Text('History'),
        ),
        NavigationRailDestination(
          icon: Icon(Icons.settings_outlined),
          selectedIcon: Icon(Icons.settings),
          label: Text('Settings'),
        ),
      ],
    );
  }
}

/// Back-compat alias for existing tests/imports.
class CaptureBottomNav extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const CaptureBottomNav({
    super.key,
    this.selectedIndex = 0,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return AppNavigation.bottom(
      selectedIndex: selectedIndex,
      onTabSelected: onTabSelected,
    );
  }
}
