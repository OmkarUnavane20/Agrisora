import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme.dart';
import '../../l10n/app_localizations.dart';
import '../../providers/locale_provider.dart';
import '../settings_screen.dart';
import 'admin_login_screen.dart';
import 'farmer_login_screen.dart';
import 'farmer_register_screen.dart';

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  void _showLanguageSheet(BuildContext context) {
    final localeProvider = Provider.of<LocaleProvider>(context, listen: false);
    final colors = AppTheme.colors(context);
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Select Language / भाषा निवडा / भाषा चुनें',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: colors.primaryText,
                  ),
                ),
                const SizedBox(height: 12),
                ListTile(
                  leading: const Text('🇬🇧', style: TextStyle(fontSize: 24)),
                  title: const Text('English'),
                  trailing: localeProvider.languageCode == 'en'
                      ? Icon(Icons.check, color: colors.primary)
                      : null,
                  onTap: () {
                    localeProvider.setLocale(const Locale('en'));
                    Navigator.pop(ctx);
                  },
                ),
                ListTile(
                  leading: const Text('🇮🇳', style: TextStyle(fontSize: 24)),
                  title: const Text('मराठी (Marathi)'),
                  trailing: localeProvider.languageCode == 'mr'
                      ? Icon(Icons.check, color: colors.primary)
                      : null,
                  onTap: () {
                    localeProvider.setLocale(const Locale('mr'));
                    Navigator.pop(ctx);
                  },
                ),
                ListTile(
                  leading: const Text('🇮🇳', style: TextStyle(fontSize: 24)),
                  title: const Text('हिन्दी (Hindi)'),
                  trailing: localeProvider.languageCode == 'hi'
                      ? Icon(Icons.check, color: colors.primary)
                      : null,
                  onTap: () {
                    localeProvider.setLocale(const Locale('hi'));
                    Navigator.pop(ctx);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isMr = Localizations.localeOf(context).languageCode == 'mr';
    final isHi = Localizations.localeOf(context).languageCode == 'hi';
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        shape: const Border(),
        elevation: 0,
        actions: [
          TextButton.icon(
            onPressed: () => _showLanguageSheet(context),
            icon: Icon(
              Icons.language,
              color: isDark ? colors.secondary : colors.primary,
              size: 20,
            ),
            label: Text(
              isMr ? 'मराठी' : (isHi ? 'हिन्दी' : 'English'),
              style: TextStyle(
                color: isDark ? colors.secondary : colors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            icon: Icon(
              Icons.settings_outlined,
              color: isDark ? colors.secondaryText : colors.primary,
            ),
            tooltip: l10n?.settings ?? 'Settings',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              // Brand Hero Header
              Center(
                child: Container(
                  width: 114,
                  height: 114,
                  alignment: Alignment.center,
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: isDark ? colors.elevatedCard : colors.softGreen,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark
                          ? colors.secondary.withValues(alpha: 0.45)
                          : colors.secondary.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: isDark
                            ? Colors.black.withValues(alpha: 0.32)
                            : Colors.black.withValues(alpha: 0.06),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: ClipOval(
                    child: Container(
                      width: 104,
                      height: 104,
                      color: Colors.white,
                      alignment: Alignment.center,
                      child: Image.asset(
                        'assets/app_logo.png',
                        width: 88,
                        height: 88,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Text(
                l10n?.appTitle ?? 'Agrisora',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                  letterSpacing: 0.6,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                l10n?.welcomeTagline ?? 'AI-Based Crop Disease Prediction & Smart Farming Assistant',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  color: isDark ? colors.mutedText : colors.secondaryText,
                  height: 1.35,
                ),
              ),
              const SizedBox(height: 34),

              // Portal Role Cards
              // 1. Farmer Portal
              _PortalCard(
                title: l10n?.farmerPortal ?? 'Farmer Portal',
                subtitle: isMr
                    ? 'पीक शिफारस, रोग निदान, बाजारभाव आणि स्मार्ट सिंचन'
                    : (isHi
                        ? 'फसल सिफारिश, रोग पहचान, मंडी भाव और सिंचाई सलाह'
                        : 'Crop advisory, disease diagnostics, market prices & irrigation'),
                icon: Icons.agriculture_rounded,
                primaryColor: colors.primary,
                onLoginTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FarmerLoginScreen()),
                  );
                },
                onRegisterTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FarmerRegisterScreen()),
                  );
                },
                loginText: l10n?.farmerLoginLink ?? 'Farmer Login',
                registerText: l10n?.registerNow ?? 'Register Now',
              ),

              const SizedBox(height: 20),

              // 2. Admin Portal
              _AdminPortalCard(
                title: l10n?.adminPortal ?? 'Admin Portal',
                subtitle: l10n?.adminSubtitle ?? 'Agricultural Department & System Administration',
                icon: Icons.admin_panel_settings_rounded,
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AdminLoginScreen()),
                  );
                },
              ),

              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }
}

class _PortalCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color primaryColor;
  final VoidCallback onLoginTap;
  final VoidCallback onRegisterTap;
  final String loginText;
  final String registerText;

  const _PortalCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.primaryColor,
    required this.onLoginTap,
    required this.onRegisterTap,
    required this.loginText,
    required this.registerText,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    final badgeAccent = isDark ? colors.secondary : primaryColor;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: isDark
                ? Colors.black.withValues(alpha: 0.25)
                : primaryColor.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark ? colors.selectedSurface : primaryColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: badgeAccent, size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: colors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: isDark ? colors.mutedText : colors.secondaryText,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: onLoginTap,
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 1,
            ),
            child: Text(
              loginText,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton(
            onPressed: onRegisterTap,
            style: OutlinedButton.styleFrom(
              backgroundColor: Colors.transparent,
              padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              registerText,
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdminPortalCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _AdminPortalCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = AppTheme.colors(context);
    final isDark = AppTheme.isDark(context);
    final accentColor = isDark ? colors.secondary : colors.primary;
    return Material(
      color: isDark ? colors.surface : colors.softGreen,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: colors.border, width: 1.2),
            boxShadow: isDark
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : null,
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(11),
                decoration: BoxDecoration(
                  color: isDark ? colors.selectedSurface : colors.primary.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(Icons.security_rounded, color: accentColor, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.bold,
                        color: colors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: isDark ? colors.mutedText : colors.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.arrow_forward_ios_rounded, size: 16, color: accentColor),
            ],
          ),
        ),
      ),
    );
  }
}
