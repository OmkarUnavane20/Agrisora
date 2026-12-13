import 'package:flutter/material.dart';

import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../screens/chatbot_screen.dart';
import '../screens/crop_screen.dart';
import '../screens/home_screen.dart';
import '../screens/profile_screen.dart';
import '../widgets/app_drawer.dart';

class FarmerShell extends StatefulWidget {
  final int initialIndex;

  const FarmerShell({super.key, this.initialIndex = 0});

  @override
  State<FarmerShell> createState() => _FarmerShellState();
}

class _FarmerShellState extends State<FarmerShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  late int _currentIndex;
  late String _activeDrawerKey;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex.clamp(0, 3);
    _activeDrawerKey = _drawerKeyForTab(_currentIndex);
  }

  String _drawerKeyForTab(int index) {
    switch (index) {
      case 1:
        return 'crop_history';
      case 2:
        return 'ai_assistant';
      case 3:
        return 'profile';
      default:
        return 'dashboard';
    }
  }

  void _openDrawer() {
    _scaffoldKey.currentState?.openDrawer();
  }

  void _selectTab(int index) {
    if (index == _currentIndex) return;
    setState(() {
      _currentIndex = index;
      _activeDrawerKey = _drawerKeyForTab(index);
    });
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);

    return PopScope(
      canPop: _currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _currentIndex != 0) {
          _selectTab(0);
        }
      },
      child: Scaffold(
        key: _scaffoldKey,
        drawer: AppDrawer(
          activeKey: _activeDrawerKey,
          onSelectBottomTab: _selectTab,
          onSelectDrawerKey: (key) => setState(() => _activeDrawerKey = key),
        ),
        body: IndexedStack(
          index: _currentIndex,
          children: [
            HomeScreen(onOpenDrawer: _openDrawer),
            CropScreen(initialTab: 1, onOpenDrawer: _openDrawer),
            ChatbotScreen(onOpenDrawer: _openDrawer),
            ProfileScreen(onOpenDrawer: _openDrawer),
          ],
        ),
        bottomNavigationBar: Container(
          decoration: BoxDecoration(
            color: isDark ? colors.secondaryBackground : colors.surface,
            border: Border(top: BorderSide(color: colors.border, width: 1)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.06),
                blurRadius: 10,
                offset: const Offset(0, -2),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            child: NavigationBarTheme(
              data: NavigationBarThemeData(
                labelTextStyle: WidgetStateProperty.resolveWith((states) {
                  final selected = states.contains(WidgetState.selected);
                  return TextStyle(
                    fontSize: 11.5,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    color: selected ? colors.primary : colors.secondaryText,
                  );
                }),
              ),
              child: NavigationBar(
                height: 66,
                selectedIndex: _currentIndex,
                onDestinationSelected: _selectTab,
                backgroundColor: isDark ? colors.secondaryBackground : colors.surface,
                indicatorColor: isDark ? colors.selectedSurface : colors.softGreen,
                elevation: 0,
                labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
                destinations: [
                NavigationDestination(
                  icon: Icon(Icons.home_outlined, color: colors.secondaryText),
                  selectedIcon: Icon(Icons.home_rounded, color: colors.primary),
                  label: l10n.navHome,
                ),
                NavigationDestination(
                  icon: Icon(Icons.spa_outlined, color: colors.secondaryText),
                  selectedIcon: Icon(Icons.spa_rounded, color: colors.primary),
                  label: l10n.navMyCrops,
                ),
                NavigationDestination(
                  icon: Icon(Icons.smart_toy_outlined, color: colors.secondaryText),
                  selectedIcon: Icon(Icons.smart_toy_rounded, color: colors.primary),
                  label: l10n.navAiAssistant,
                ),
                  NavigationDestination(
                    icon: Icon(Icons.person_outline, color: colors.secondaryText),
                    selectedIcon: Icon(Icons.person_rounded, color: colors.primary),
                    label: l10n.navProfile,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
