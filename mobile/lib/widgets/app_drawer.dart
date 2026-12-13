import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme.dart';
import '../l10n/app_localizations.dart';
import '../providers/auth_provider.dart';
import '../screens/crop_screen.dart';
import '../screens/disease_screen.dart';
import '../screens/expenses_screen.dart';
import '../screens/irrigation_screen.dart';
import '../screens/marketplace_screen.dart';
import '../screens/notifications_screen.dart';
import '../screens/price_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/weather_screen.dart';

class AppDrawer extends StatelessWidget {
  final String activeKey;
  final ValueChanged<int> onSelectBottomTab;
  final ValueChanged<String> onSelectDrawerKey;

  const AppDrawer({
    super.key,
    required this.activeKey,
    required this.onSelectBottomTab,
    required this.onSelectDrawerKey,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    AuthProvider? auth;
    try {
      auth = Provider.of<AuthProvider>(context);
    } catch (_) {
      auth = null;
    }
    final user = auth?.currentUser;

    final locationParts = [user?.village, user?.district, user?.state]
        .where((s) => s != null && s.trim().isNotEmpty)
        .join(', ');

    return Drawer(
      backgroundColor: isDark ? colors.secondaryBackground : colors.surface,
      child: Column(
        children: [
          // Branded Header + Farmer Profile Info
          Container(
            width: double.infinity,
            padding: EdgeInsets.fromLTRB(
              18,
              MediaQuery.of(context).padding.top + 18,
              18,
              18,
            ),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isDark
                    ? [colors.surface, colors.secondaryBackground]
                    : [Theme.of(context).colorScheme.primary, colors.primary],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              border: Border(bottom: BorderSide(color: colors.border)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: isDark ? colors.primary : Colors.white70,
                          width: 1.5,
                        ),
                      ),
                      child: ClipOval(
                        child: Image.asset('assets/app_logo.png', fit: BoxFit.contain),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            l10n.appTitle,
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              color: isDark ? colors.primaryText : Colors.white,
                            ),
                          ),
                          Text(
                            user != null && user.name.isNotEmpty
                                ? user.name
                                : l10n.welcomeFarmer,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: isDark ? colors.primary : Colors.white.withValues(alpha: 0.92),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (user != null && user.email.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    user.email,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: isDark ? colors.secondaryText : Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
                if (locationParts.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 13,
                        color: isDark ? colors.mutedText : Colors.white70,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          locationParts,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark ? colors.mutedText : Colors.white70,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Navigation Links
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              children: [
                _drawerItem(
                  context,
                  itemKey: 'dashboard',
                  icon: Icons.dashboard_outlined,
                  label: l10n.drawerDashboard,
                  onTap: () {
                    Navigator.pop(context);
                    onSelectDrawerKey('dashboard');
                    onSelectBottomTab(0);
                  },
                ),
                _drawerItem(
                  context,
                  itemKey: 'crop_rec',
                  icon: Icons.grass_outlined,
                  label: l10n.drawerCropRecommendation,
                  onTap: () => _pushScreen(context, 'crop_rec', const CropScreen(initialTab: 0)),
                ),
                _drawerItem(
                  context,
                  itemKey: 'disease',
                  icon: Icons.camera_alt_outlined,
                  label: l10n.drawerDiseaseDetection,
                  onTap: () => _pushScreen(context, 'disease', const DiseaseScreen(initialTab: 0)),
                ),
                _drawerItem(
                  context,
                  itemKey: 'crop_history',
                  icon: Icons.spa_outlined,
                  label: l10n.drawerMyCropHistory,
                  onTap: () {
                    Navigator.pop(context);
                    onSelectDrawerKey('crop_history');
                    onSelectBottomTab(1);
                  },
                ),
                _drawerItem(
                  context,
                  itemKey: 'disease_history',
                  icon: Icons.history,
                  label: l10n.drawerDiseaseHistory,
                  onTap: () => _pushScreen(context, 'disease_history', const DiseaseScreen(initialTab: 1)),
                ),
                _drawerItem(
                  context,
                  itemKey: 'weather',
                  icon: Icons.wb_sunny_outlined,
                  label: l10n.drawerWeatherInfo,
                  onTap: () => _pushScreen(context, 'weather', const WeatherScreen()),
                ),
                _drawerItem(
                  context,
                  itemKey: 'calendar',
                  icon: Icons.calendar_month_outlined,
                  label: l10n.drawerFarmingCalendar,
                  onTap: () => _pushScreen(context, 'calendar', const IrrigationScreen(initialTab: 1)),
                ),
                _drawerItem(
                  context,
                  itemKey: 'irrigation',
                  icon: Icons.water_drop_outlined,
                  label: l10n.drawerIrrigation,
                  onTap: () => _pushScreen(context, 'irrigation', const IrrigationScreen(initialTab: 0)),
                ),
                _drawerItem(
                  context,
                  itemKey: 'expenses',
                  icon: Icons.account_balance_wallet_outlined,
                  label: l10n.drawerExpenses,
                  onTap: () => _pushScreen(context, 'expenses', const ExpensesScreen(initialTab: 0)),
                ),
                _drawerItem(
                  context,
                  itemKey: 'profit',
                  icon: Icons.calculate_outlined,
                  label: l10n.drawerProfitCalculator,
                  onTap: () => _pushScreen(context, 'profit', const ExpensesScreen(initialTab: 1)),
                ),
                _drawerItem(
                  context,
                  itemKey: 'price',
                  icon: Icons.trending_up,
                  label: l10n.drawerPricePrediction,
                  onTap: () => _pushScreen(context, 'price', const PriceScreen()),
                ),
                _drawerItem(
                  context,
                  itemKey: 'marketplace',
                  icon: Icons.storefront_outlined,
                  label: l10n.drawerMarketplace,
                  onTap: () => _pushScreen(context, 'marketplace', const MarketplaceScreen()),
                ),
                _drawerItem(
                  context,
                  itemKey: 'notifications',
                  icon: Icons.notifications_outlined,
                  label: l10n.drawerNotifications,
                  onTap: () => _pushScreen(context, 'notifications', const NotificationsScreen()),
                ),
                const Divider(height: 16),
                _drawerItem(
                  context,
                  itemKey: 'language',
                  icon: Icons.language,
                  label: l10n.drawerLanguageSettings,
                  onTap: () => _pushScreen(context, 'language', const SettingsScreen()),
                ),
                _drawerItem(
                  context,
                  itemKey: 'theme',
                  icon: Icons.palette_outlined,
                  label: l10n.drawerThemeSettings,
                  onTap: () => _pushScreen(context, 'theme', const SettingsScreen()),
                ),
                _drawerItem(
                  context,
                  itemKey: 'help',
                  icon: Icons.help_outline,
                  label: l10n.drawerHelpSupport,
                  onTap: () {
                    Navigator.pop(context);
                    _showHelpDialog(context, l10n);
                  },
                ),
                _drawerItem(
                  context,
                  itemKey: 'about',
                  icon: Icons.info_outline,
                  label: l10n.drawerAbout,
                  onTap: () {
                    Navigator.pop(context);
                    _showAboutDialog(context, l10n);
                  },
                ),
                const Divider(height: 16),
                ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  leading: Icon(Icons.logout, color: colors.errorText),
                  title: Text(
                    l10n.logout,
                    style: TextStyle(
                      color: colors.errorText,
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                    ),
                  ),
                  onTap: () => _confirmLogout(context, l10n, auth),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _pushScreen(BuildContext context, String key, Widget screen) {
    Navigator.pop(context);
    onSelectDrawerKey(key);
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  Widget _drawerItem(
    BuildContext context, {
    required String itemKey,
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final colors = AppTheme.colors(context);
    final isSelected = activeKey == itemKey;
    return ListTile(
      dense: true,
      selected: isSelected,
      selectedTileColor: colors.selectedSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      leading: Icon(
        icon,
        color: isSelected ? colors.primary : colors.secondaryText,
        size: 22,
      ),
      title: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 14,
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color: isSelected ? colors.primary : colors.primaryText,
        ),
      ),
      onTap: onTap,
    );
  }

  void _showHelpDialog(BuildContext context, AppLocalizations l10n) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.help_outline, color: AppTheme.colors(ctx).primary),
            const SizedBox(width: 8),
            Expanded(child: Text(l10n.helpSupportTitle)),
          ],
        ),
        content: SingleChildScrollView(
          child: Text(
            l10n.helpSupportBody,
            style: const TextStyle(fontSize: 13.5, height: 1.45),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.closeLabel),
          ),
        ],
      ),
    );
  }

  void _showAboutDialog(BuildContext context, AppLocalizations l10n) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.eco, color: AppTheme.colors(ctx).primary),
            const SizedBox(width: 8),
            Expanded(child: Text(l10n.aboutApp)),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(l10n.aboutDescription, style: const TextStyle(fontSize: 13.5, height: 1.45)),
              const SizedBox(height: 12),
              Text(
                l10n.aboutVersionFooter,
                style: TextStyle(fontSize: 12, color: AppTheme.colors(ctx).secondaryText),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.closeLabel),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmLogout(
    BuildContext context,
    AppLocalizations l10n,
    AuthProvider? auth,
  ) async {
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.confirmLogoutTitle),
        content: Text(l10n.confirmLogoutMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: isDark ? colors.errorText : Colors.red.shade700,
              foregroundColor: isDark ? const Color(0xFF0F172A) : Colors.white,
            ),
            child: Text(l10n.logout),
          ),
        ],
      ),
    );
    if (confirmed == true && context.mounted) {
      Navigator.pop(context); // Close drawer
      await auth?.logout();
      if (context.mounted) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    }
  }
}
