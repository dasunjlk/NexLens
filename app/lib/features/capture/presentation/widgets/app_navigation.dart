import 'package:material_ui/material_ui.dart';

import 'capture_colors.dart';
import 'capture_panel_metrics.dart';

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
      return ColoredBox(
        color: CaptureColors.surface,
        child: SafeArea(
          top: false,
          left: false,
          right: false,
          child: Theme(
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
                  selectedIcon: Icon(
                    Icons.camera_alt,
                    color: CaptureColors.accent,
                  ),
                  label: 'Camera',
                ),
                NavigationDestination(
                  icon: Icon(
                    Icons.history_outlined,
                    color: CaptureColors.onSurfaceMuted,
                  ),
                  selectedIcon: Icon(
                    Icons.history,
                    color: CaptureColors.accent,
                  ),
                  label: 'History',
                ),
                NavigationDestination(
                  icon: Icon(
                    Icons.settings_outlined,
                    color: CaptureColors.onSurfaceMuted,
                  ),
                  selectedIcon: Icon(
                    Icons.settings,
                    color: CaptureColors.accent,
                  ),
                  label: 'Settings',
                ),
              ],
            ),
          ),
        ),
      );
    }

    final insets = MediaQuery.paddingOf(context);
    final contentWidth = railMinWidth ?? (compact ? 56.0 : 80.0);

    return ColoredBox(
      color: CaptureColors.surface,
      child: SizedBox(
        width: contentWidth + insets.left,
        child: Padding(
          padding: EdgeInsets.only(
            left: insets.left,
            top: insets.top + CapturePanelMetrics.panelVerticalPadding,
            bottom: insets.bottom + CapturePanelMetrics.panelVerticalPadding,
          ),
          child: SizedBox(
            key: const Key('app-navigation-rail-content'),
            width: contentWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _RailDestination(
                  index: 0,
                  selectedIndex: selectedIndex,
                  label: 'Camera',
                  icon: Icons.camera_alt_outlined,
                  selectedIcon: Icons.camera_alt,
                  onTap: onTabSelected,
                ),
                const SizedBox(
                  height: CapturePanelMetrics.railDestinationSpacing,
                ),
                _RailDestination(
                  index: 1,
                  selectedIndex: selectedIndex,
                  label: 'History',
                  icon: Icons.history_outlined,
                  selectedIcon: Icons.history,
                  onTap: onTabSelected,
                ),
                const SizedBox(
                  height: CapturePanelMetrics.railDestinationSpacing,
                ),
                _RailDestination(
                  index: 2,
                  selectedIndex: selectedIndex,
                  label: 'Settings',
                  icon: Icons.settings_outlined,
                  selectedIcon: Icons.settings,
                  onTap: onTabSelected,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RailDestination extends StatelessWidget {
  final int index;
  final int selectedIndex;
  final String label;
  final IconData icon;
  final IconData selectedIcon;
  final ValueChanged<int> onTap;

  const _RailDestination({
    required this.index,
    required this.selectedIndex,
    required this.label,
    required this.icon,
    required this.selectedIcon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final selected = index == selectedIndex;

    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: SizedBox(
        key: Key('rail-destination-$index'),
        width: CapturePanelMetrics.railIndicatorWidth,
        height: CapturePanelMetrics.railIndicatorHeight,
        child: Material(
          color: selected ? CaptureColors.surfaceElevated : Colors.transparent,
          borderRadius: BorderRadius.circular(
            CapturePanelMetrics.railIndicatorHeight / 2,
          ),
          child: InkWell(
            onTap: () => onTap(index),
            borderRadius: BorderRadius.circular(
              CapturePanelMetrics.railIndicatorHeight / 2,
            ),
            child: Center(
              child: Icon(
                selected ? selectedIcon : icon,
                size: 24,
                color: selected
                    ? CaptureColors.accent
                    : CaptureColors.onSurfaceMuted,
              ),
            ),
          ),
        ),
      ),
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
